const codeinkDB = require('../db');
const sendError = (res, err) =>
  res.status(500).json({ message: 'Erro no banco', error: err.message });

exports.list = (req, res) => {
  const { start, end } = req.query;
  const filters = [];
  const values = [];
  if (start) {
    filters.push('b.date >= ?');
    values.push(start);
  }
  if (end) {
    filters.push('b.date <= ?');
    values.push(end);
  }
  const tattooerId = Number(req.query.tattooerId);
  if (Number.isInteger(tattooerId) && tattooerId > 0) {
    filters.push('b.tattooerId = ?');
    values.push(tattooerId);
  }
  const where = filters.length ? `where ${filters.join(' and ')}` : '';

  codeinkDB.query(
    `select b.*, u.nome as clientName, u.email as clientEmail,
            t.nome as tattooerName, (b.value - b.cost) as profit
       from ${codeinkDB.bookings} b
       left join ${codeinkDB.users} u on u.id = b.userId
       left join ${codeinkDB.users} t on t.id = b.tattooerId
       ${where}
      order by b.date desc, b.time desc`,
    values,
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.dashboard = (req, res) => {
  const { start, end } = req.query;
  if (!start || !end) {
    return res.status(400).json({ message: 'Informe as datas start e end' });
  }

  codeinkDB.query(
    `select
       count(*) as totalBookings,
       sum(status = 'PENDENTE') as pending,
       sum(status = 'CONFIRMADO') as confirmed,
       sum(status = 'CONCLUIDO') as completed,
       sum(status = 'CANCELADO') as canceled,
       coalesce(sum(case when status = 'CONCLUIDO' then value else 0 end), 0) as revenue,
       coalesce(sum(case when status = 'CONCLUIDO' then cost else 0 end), 0) as cost,
       coalesce(sum(case when status = 'CONCLUIDO' then value - cost else 0 end), 0) as profit
     from ${codeinkDB.bookings}
     where date between ? and ?`,
    [start, end],
    (err, rows) => (err ? sendError(res, err) : res.json(rows[0])),
  );
};

exports.update = (req, res) => {
  const id = Number(req.params.id);
  const { status, value, cost, tattooerId } = req.body || {};
  const allowedStatuses = ['PENDENTE', 'CONFIRMADO', 'CONCLUIDO', 'CANCELADO'];

  if (!Number.isInteger(id) || id <= 0 || !allowedStatuses.includes(status)) {
    return res.status(400).json({ message: 'Dados do agendamento invalidos' });
  }

  const parsedValue = Number(value);
  const parsedCost = Number(cost);
  const parsedTattooerId = tattooerId == null ? null : Number(tattooerId);
  if (!Number.isFinite(parsedValue) || parsedValue < 0 || !Number.isFinite(parsedCost) || parsedCost < 0) {
    return res.status(400).json({ message: 'Valor e custo devem ser numeros positivos' });
  }
  if (parsedTattooerId != null && (!Number.isInteger(parsedTattooerId) || parsedTattooerId <= 0)) {
    return res.status(400).json({ message: 'Tatuador invalido' });
  }

  codeinkDB.query(
    `update ${codeinkDB.bookings} set status = ?, value = ?, cost = ?, tattooerId = ? where id = ?`,
    [status, parsedValue, parsedCost, parsedTattooerId, id],
    (err, result) => {
      if (err) return sendError(res, err);
      if (!result.affectedRows) return res.status(404).json({ message: 'Agendamento nao encontrado' });
      return res.json({ id, status, value: parsedValue, cost: parsedCost, tattooerId: parsedTattooerId, profit: parsedValue - parsedCost });
    },
  );
};

exports.tattooers = (_, res) =>
  codeinkDB.query(
    `select id, nome as name, email, telefone as phone, tipo as role
       from ${codeinkDB.users} where tipo = 'TATUADOR' order by nome`,
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );

exports.create = async (req, res) => {
  const { date, time, style, note, userId } = req.body || {};
  const parsedUserId = Number(userId);
  const dateMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(date || ''));
  const timeMatch = /^(\d{2}):(\d{2})(?::\d{2})?$/.exec(String(time || ''));

  if (!Number.isInteger(parsedUserId) || parsedUserId <= 0) {
    return res.status(401).json({ message: 'Entre novamente para realizar o agendamento' });
  }
  if (!dateMatch) {
    return res.status(400).json({ message: 'Selecione uma data valida' });
  }
  const year = Number(dateMatch[1]);
  const month = Number(dateMatch[2]);
  const day = Number(dateMatch[3]);
  const selectedDate = new Date(year, month - 1, day);
  if (
    selectedDate.getFullYear() !== year ||
    selectedDate.getMonth() !== month - 1 ||
    selectedDate.getDate() !== day
  ) {
    return res.status(400).json({ message: 'A data selecionada nao existe' });
  }
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  if (selectedDate < today) {
    return res.status(400).json({ message: 'Nao e possivel agendar uma data passada' });
  }
  if (!timeMatch || Number(timeMatch[1]) > 23 || Number(timeMatch[2]) > 59) {
    return res.status(400).json({ message: 'Selecione um horario valido' });
  }
  if (!String(style || '').trim()) {
    return res.status(400).json({ message: 'Informe o estilo da tatuagem' });
  }

  try {
    const db = codeinkDB.promise();
    const [users] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'CLIENTE' limit 1`,
      [parsedUserId],
    );
    if (!users.length) {
      return res.status(403).json({ message: 'O agendamento deve ser feito por um cliente valido' });
    }

    const normalizedTime = `${timeMatch[1]}:${timeMatch[2]}:00`;
    const [result] = await db.query(
      `insert into ${codeinkDB.bookings} (date, time, style, note, userId)
       values (?, ?, ?, ?, ?)`,
      [date, normalizedTime, style.trim(), String(note || '').trim() || null, parsedUserId],
    );
    return res.status(201).json({
      id: result.insertId,
      date,
      time: normalizedTime,
      style: style.trim(),
      note: String(note || '').trim(),
      userId: parsedUserId,
      value: 0,
      cost: 0,
      status: 'PENDENTE',
    });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.remove = (req, res) => {
  const id = Number(req.params.id);
  codeinkDB.query(`delete from ${codeinkDB.bookings} where id = ?`, [id], (err, result) => {
    if (err) return sendError(res, err);
    if (!result.affectedRows) return res.status(404).json({ message: 'Agendamento nao encontrado' });
    res.json({ id });
  });
};
