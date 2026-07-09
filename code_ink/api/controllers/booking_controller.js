const codeinkDB = require('../db');
const sendError = (res, err) => res.status(500).json({ message: 'Erro no banco', error: err.message });

exports.list = (_, res) =>
  codeinkDB.query(`select * from ${codeinkDB.bookings} order by id desc`, (err, rows) =>
    err ? sendError(res, err) : res.json(rows),
  );

exports.create = (req, res) => {
  const { date, time, style, note, userId } = req.body;
  codeinkDB.query(
    `insert into ${codeinkDB.bookings} (date, time, style, note, userId) values (?, ?, ?, ?, ?)`,
    [date, time, style, note, userId || null],
    (err, result) => {
      if (err) return sendError(res, err);
      res.status(201).json({ id: result.insertId, date, time, style, note, userId });
    },
  );
};

exports.remove = (req, res) => {
  const id = Number(req.params.id);
  codeinkDB.query(`delete from ${codeinkDB.bookings} where id = ?`, [id], (err, result) => {
    if (err) return sendError(res, err);
    if (!result.affectedRows) return res.status(404).json({ message: 'Agendamento nao encontrado' });
    res.json({ id });
  });
};
