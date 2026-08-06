const codeinkDB = require('../db');
const sendError = (res, err) => res.status(500).json({ message: 'Erro no banco', error: err.message });

exports.list = (req, res) => {
  const tattooerId = Number(req.query.tattooerId);
  const where = Number.isInteger(tattooerId) && tattooerId > 0 ? 'where p.tattooerId = ?' : '';
  const values = where ? [tattooerId] : [];
  codeinkDB.query(
    `select p.*, u.nome as tattooerName,
            coalesce(u.profileImage, '') as tattooerProfileImage
       from ${codeinkDB.portfolio} p
       join ${codeinkDB.users} u on u.id = p.tattooerId
       ${where} order by p.id desc`,
    values,
    (err, rows) => (err ? sendError(res, err) : res.json(rows)),
  );
};

exports.create = async (req, res) => {
  const { title, style, image, tattooerId } = req.body || {};
  if (!title || !style || !image || !Number.isInteger(Number(tattooerId))) {
    return res.status(400).json({ message: 'Titulo, estilo, imagem e tatuador sao obrigatorios' });
  }
  if (String(image).length > 900000) {
    return res.status(413).json({ message: 'A imagem excede o limite de 650 KB' });
  }
  try {
    const db = codeinkDB.promise();
    const [tattooers] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'TATUADOR' limit 1`,
      [Number(tattooerId)],
    );
    if (!tattooers.length) return res.status(400).json({ message: 'Tatuador nao cadastrado' });
    const [result] = await db.query(
      `insert into ${codeinkDB.portfolio} (tattooerId, title, style, image) values (?, ?, ?, ?)`,
      [Number(tattooerId), title.trim(), style.trim(), image],
    );
    return res.status(201).json({ id: result.insertId, tattooerId: Number(tattooerId), title, style, image });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.update = async (req, res) => {
  const id = Number(req.params.id);
  const tattooerId = Number(req.body?.tattooerId);
  const adminId = Number(req.body?.adminId);
  if (!Number.isInteger(id) || id <= 0 || !Number.isInteger(tattooerId) || tattooerId <= 0) {
    return res.status(400).json({ message: 'Arte ou tatuador invalido' });
  }
  try {
    const db = codeinkDB.promise();
    const [admins] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'ADMIN' limit 1`,
      [adminId],
    );
    if (!admins.length) return res.status(403).json({ message: 'Acesso restrito ao administrador' });
    const [tattooers] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'TATUADOR' limit 1`,
      [tattooerId],
    );
    if (!tattooers.length) return res.status(400).json({ message: 'Tatuador nao cadastrado' });
    const [result] = await db.query(
      `update ${codeinkDB.portfolio} set tattooerId = ? where id = ?`,
      [tattooerId, id],
    );
    if (!result.affectedRows) return res.status(404).json({ message: 'Arte nao encontrada' });
    return res.json({ id, tattooerId });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.remove = async (req, res) => {
  const id = Number(req.params.id);
  const adminId = Number(req.query.adminId);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ message: 'Arte invalida' });
  }
  try {
    const db = codeinkDB.promise();
    const [admins] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'ADMIN' limit 1`,
      [adminId],
    );
    if (!admins.length) return res.status(403).json({ message: 'Acesso restrito ao administrador' });
    const [result] = await db.query(`delete from ${codeinkDB.portfolio} where id = ?`, [id]);
    if (!result.affectedRows) return res.status(404).json({ message: 'Arte nao encontrada' });
    return res.json({ id });
  } catch (err) {
    return sendError(res, err);
  }
};
