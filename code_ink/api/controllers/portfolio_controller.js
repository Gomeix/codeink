const codeinkDB = require('../db');
const sendError = (res, err) => res.status(500).json({ message: 'Erro no banco', error: err.message });

exports.list = (req, res) => {
  const tattooerId = Number(req.query.tattooerId);
  const where = Number.isInteger(tattooerId) && tattooerId > 0 ? 'where p.tattooerId = ?' : '';
  const values = where ? [tattooerId] : [];
  codeinkDB.query(
    `select p.*, u.nome as tattooerName
       from ${codeinkDB.portfolio} p
       join ${codeinkDB.users} u on u.id = p.tattooerId
       ${where} order by p.id desc`,
    values,
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.create = (req, res) => {
  const { title, style, image, tattooerId } = req.body || {};
  if (!title || !style || !image || !Number.isInteger(Number(tattooerId))) {
    return res.status(400).json({ message: 'Titulo, estilo, imagem e tatuador sao obrigatorios' });
  }
  codeinkDB.query(
    `insert into ${codeinkDB.portfolio} (tattooerId, title, style, image) values (?, ?, ?, ?)`,
    [Number(tattooerId), title.trim(), style.trim(), image],
    (err, result) => {
      if (err) return sendError(res, err);
      res.status(201).json({ id: result.insertId, tattooerId: Number(tattooerId), title, style, image });
    },
  );
};
