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

exports.update = async (req, res) => {
  const id = Number(req.params.id);
  const { status, value, cost, tattooerId } = req.body || {};
  const allowedStatuses = ['PENDENTE', 'CONFIRMADO', 'APROVADO_CLIENTE', 'CONCLUIDO', 'CANCELADO'];

  if (!Number.isInteger(id) || id <= 0 || !allowedStatuses.includes(status)) {
    return res.status(400).json({ message: 'Dados do agendamento invalidos' });
  }

  const parsedValue = Number(value);
  const parsedCost = Number(cost);
  const parsedTattooerId = tattooerId == null ? null : Number(tattooerId);
  if (!Number.isFinite(parsedValue) || parsedValue < 0 || !Number.isFinite(parsedCost) || parsedCost < 0) {
    return res.status(400).json({ message: 'Valor e custo devem ser numeros positivos' });
  }
  if (status === 'CONFIRMADO' && parsedValue <= 0) {
    return res.status(400).json({ message: 'Informe o preco para confirmar o atendimento' });
  }
  if (parsedTattooerId != null && (!Number.isInteger(parsedTattooerId) || parsedTattooerId <= 0)) {
    return res.status(400).json({ message: 'Tatuador invalido' });
  }

  const db = codeinkDB.promise();
  try {
    await db.beginTransaction();
    const [bookings] = await db.query(
      `select userId, style, status from ${codeinkDB.bookings} where id = ? limit 1`,
      [id],
    );
    if (!bookings.length) {
      await db.rollback();
      return res.status(404).json({ message: 'Agendamento nao encontrado' });
    }
    if (status === 'CONCLUIDO' && bookings[0].status !== 'APROVADO_CLIENTE') {
      await db.rollback();
      return res.status(400).json({ message: 'O cliente precisa aceitar o orcamento antes da conclusao' });
    }
    await db.query(
      `update ${codeinkDB.bookings} set status = ?, value = ?, cost = ?, tattooerId = ? where id = ?`,
      [status, parsedValue, parsedCost, parsedTattooerId, id],
    );
    if (status === 'CONFIRMADO' && bookings[0].userId) {
      await db.query(
        `insert into booking_notifications
         (bookingId, clientId, type, title, message, price, readAt)
         values (?, ?, 'QUOTE', ?, ?, ?, null)
         on duplicate key update title = values(title), message = values(message),
         type = 'QUOTE', price = values(price), readAt = null, createdAt = current_timestamp`,
        [
          id,
          bookings[0].userId,
          'Agendamento aprovado',
          `Seu atendimento de ${bookings[0].style} foi aprovado pelo valor de R$ ${parsedValue.toFixed(2)}.`,
          parsedValue,
        ],
      );
    } else if (status === 'CONCLUIDO' && bookings[0].userId) {
      await db.query(
        `insert into booking_notifications
         (bookingId, clientId, type, title, message, price, readAt)
         values (?, ?, 'FEEDBACK', ?, ?, ?, null)
         on duplicate key update title = values(title), message = values(message),
         type = 'FEEDBACK', price = values(price), readAt = null, createdAt = current_timestamp`,
        [
          id,
          bookings[0].userId,
          'Conte como foi sua experiência',
          `Seu atendimento de ${bookings[0].style} foi concluido. Avalie o espaco, o tatuador, o desenho e o resultado.`,
          parsedValue,
        ],
      );
    } else if (status !== 'APROVADO_CLIENTE') {
      await db.query(`delete from booking_notifications where bookingId = ?`, [id]);
    }
    await db.commit();
    return res.json({ id, status, value: parsedValue, cost: parsedCost, tattooerId: parsedTattooerId, profit: parsedValue - parsedCost });
  } catch (err) {
    try {
      await db.rollback();
    } catch (_) {
      // Ignora rollback fora de transacao.
    }
    return sendError(res, err);
  }
};

exports.tattooers = (_, res) =>
  codeinkDB.query(
    `select u.id, u.nome as name, u.email, u.telefone as phone, u.tipo as role,
            coalesce(u.profileImage, '') as profileImage,
            coalesce(t.biografia, '') as biography,
            coalesce(t.estiloPrincipal, '') as mainStyle,
            coalesce(t.instagram, '') as instagram
       from ${codeinkDB.users} u
       left join ${codeinkDB.tattooers} t on t.usuario_id = u.id
      where u.tipo = 'TATUADOR' order by u.nome`,
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );

exports.completedByClient = (req, res) => {
  const userId = Number(req.params.userId);
  if (!Number.isInteger(userId) || userId <= 0) {
    return res.status(400).json({ message: 'Cliente invalido' });
  }
  return codeinkDB.query(
    `select b.*, t.nome as tattooerName,
            f.drawingRating, f.comfortRating, f.tattooerRating, f.resultRating
       from ${codeinkDB.bookings} b
       left join ${codeinkDB.users} t on t.id = b.tattooerId
       left join booking_feedback f on f.bookingId = b.id
      where b.userId = ? and b.status = 'CONCLUIDO'
      order by b.date desc, b.time desc`,
    [userId],
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.activeByClient = (req, res) => {
  const userId = Number(req.params.userId);
  if (!Number.isInteger(userId) || userId <= 0) {
    return res.status(400).json({ message: 'Cliente invalido' });
  }
  return codeinkDB.query(
    `select b.*, t.nome as tattooerName,
            coalesce(t.profileImage, '') as tattooerProfileImage
       from ${codeinkDB.bookings} b
       left join ${codeinkDB.users} t on t.id = b.tattooerId
      where b.userId = ? and b.status in ('PENDENTE', 'CONFIRMADO', 'APROVADO_CLIENTE')
      order by b.date asc, b.time asc`,
    [userId],
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.acceptQuote = async (req, res) => {
  const bookingId = Number(req.params.id);
  const userId = Number(req.body?.userId);
  if (!Number.isInteger(bookingId) || bookingId <= 0 || !Number.isInteger(userId) || userId <= 0) {
    return res.status(400).json({ message: 'Agendamento ou cliente invalido' });
  }
  try {
    const db = codeinkDB.promise();
    const [result] = await db.query(
      `update ${codeinkDB.bookings}
          set status = 'APROVADO_CLIENTE'
        where id = ? and userId = ? and status = 'CONFIRMADO' and value > 0`,
      [bookingId, userId],
    );
    if (!result.affectedRows) {
      return res.status(400).json({ message: 'Este orcamento nao esta disponivel para aceite' });
    }
    await db.query(
      `update booking_notifications set readAt = current_timestamp
        where bookingId = ? and clientId = ? and type = 'QUOTE'`,
      [bookingId, userId],
    );
    return res.json({ id: bookingId, status: 'APROVADO_CLIENTE' });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.notifications = (req, res) => {
  const userId = Number(req.params.userId);
  return codeinkDB.query(
    `select id, bookingId, clientId, type, title, message, price, readAt, createdAt
       from booking_notifications where clientId = ?
      order by createdAt desc`,
    [userId],
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.readNotification = (req, res) => {
  const id = Number(req.params.id);
  const userId = Number(req.body?.userId);
  return codeinkDB.query(
    `update booking_notifications set readAt = current_timestamp
      where id = ? and clientId = ?`,
    [id, userId],
    (err, result) => {
      if (err) return sendError(res, err);
      if (!result.affectedRows) return res.status(404).json({ message: 'Notificacao nao encontrada' });
      return res.json({ id, read: true });
    },
  );
};

exports.feedback = async (req, res) => {
  const bookingId = Number(req.params.id);
  const userId = Number(req.body?.userId);
  const drawingRating = Number(req.body?.drawingRating);
  const comfortRating = Number(req.body?.comfortRating);
  const tattooerRating = Number(req.body?.tattooerRating);
  const resultRating = Number(req.body?.resultRating);
  const comment = String(req.body?.comment || '').trim().slice(0, 500);
  const ratings = [drawingRating, comfortRating, tattooerRating, resultRating];

  if (
    !Number.isInteger(bookingId) ||
    bookingId <= 0 ||
    !Number.isInteger(userId) ||
    userId <= 0 ||
    ratings.some((rating) => !Number.isInteger(rating) || rating < 1 || rating > 5)
  ) {
    return res.status(400).json({ message: 'Avaliacao invalida. Use notas de 1 a 5' });
  }

  try {
    const db = codeinkDB.promise();
    const [bookings] = await db.query(
      `select id from ${codeinkDB.bookings}
       where id = ? and userId = ? and status = 'CONCLUIDO' limit 1`,
      [bookingId, userId],
    );
    if (!bookings.length) {
      return res.status(403).json({ message: 'Somente atendimentos concluidos podem ser avaliados' });
    }
    await db.query(
      `insert into booking_feedback
       (bookingId, clientId, drawingRating, comfortRating, tattooerRating, resultRating, comment)
       values (?, ?, ?, ?, ?, ?, ?)
       on duplicate key update
       drawingRating = values(drawingRating),
       comfortRating = values(comfortRating),
       tattooerRating = values(tattooerRating),
       resultRating = values(resultRating),
       comment = values(comment),
       clientId = values(clientId)`,
      [bookingId, userId, drawingRating, comfortRating, tattooerRating, resultRating, comment],
    );
    return res.json({
      bookingId,
      drawingRating,
      comfortRating,
      tattooerRating,
      resultRating,
      comment,
    });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.feedbacks = (_, res) => codeinkDB.query(
  `select f.id, f.drawingRating, f.comfortRating, f.tattooerRating,
          f.resultRating, coalesce(f.comment, '') as comment,
          coalesce(u.nome, 'Cliente') as clientName,
          coalesce(u.profileImage, '') as clientProfileImage,
          coalesce(b.style, '') as style
     from booking_feedback f
     join ${codeinkDB.bookings} b on b.id = f.bookingId
     join ${codeinkDB.users} u on u.id = f.clientId
    where b.status = 'CONCLUIDO'
    order by f.updatedAt desc`,
  (err, rows) => (err ? sendError(res, err) : res.json(rows)),
);

exports.create = async (req, res) => {
  const { date, time, style, note, userId, tattooerId } = req.body || {};
  const parsedUserId = Number(userId);
  const parsedTattooerId = Number(tattooerId);
  const dateMatch = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(date || ''));
  const timeMatch = /^(\d{2}):(\d{2})(?::\d{2})?$/.exec(String(time || ''));

  if (!Number.isInteger(parsedUserId) || parsedUserId <= 0) {
    return res.status(401).json({ message: 'Entre novamente para realizar o agendamento' });
  }
  if (!Number.isInteger(parsedTattooerId) || parsedTattooerId <= 0) {
    return res.status(400).json({ message: 'Selecione um tatuador cadastrado' });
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

    const [tattooers] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'TATUADOR' limit 1`,
      [parsedTattooerId],
    );
    if (!tattooers.length) {
      return res.status(400).json({ message: 'O tatuador selecionado nao esta cadastrado' });
    }

    const normalizedTime = `${timeMatch[1]}:${timeMatch[2]}:00`;
    const [result] = await db.query(
      `insert into ${codeinkDB.bookings} (date, time, style, note, userId, tattooerId)
       values (?, ?, ?, ?, ?, ?)`,
      [
        date,
        normalizedTime,
        style.trim(),
        String(note || '').trim() || null,
        parsedUserId,
        parsedTattooerId,
      ],
    );
    return res.status(201).json({
      id: result.insertId,
      date,
      time: normalizedTime,
      style: style.trim(),
      note: String(note || '').trim(),
      userId: parsedUserId,
      tattooerId: parsedTattooerId,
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
