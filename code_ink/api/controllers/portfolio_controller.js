const codeinkDB = require('../db');
const sendError = (res, err) => res.status(500).json({ message: 'Erro no banco', error: err.message });

exports.list = (_, res) =>
  codeinkDB.query(`select * from ${codeinkDB.portfolio} order by id desc`, (err, rows) =>
    err ? sendError(res, err) : res.json(rows),
  );

exports.create = (req, res) => {
  const { title, style, image } = req.body;
  codeinkDB.query(
    `insert into ${codeinkDB.portfolio} (title, style, image) values (?, ?, ?)`,
    [title, style, image],
    (err, result) => {
      if (err) return sendError(res, err);
      res.status(201).json({ id: result.insertId, title, style, image });
    },
  );
};
