const codeinkDB = require('../db');
const db = codeinkDB.promise();
const sendError = (res, err) => {
  console.error(err);
  return res.status(500).json({ message: 'Erro no banco', error: err.message });
};

const userFields = `
  select
    u.id,
    c.nomeCliente as name,
    u.email,
    c.numeroCliente as phone,
    c.cpfCliente as cpf
  from ${codeinkDB.users} u
  left join ${codeinkDB.clients} c on c.idCliente = u.id
`;

exports.login = async (req, res) => {
  const { email, password } = req.body || {};

  if (!email || !password) {
    return res.status(400).json({ message: 'E-mail e senha sao obrigatorios' });
  }

  try {
    const [rows] = await db.query(
      `${userFields} where u.email = ? and u.senha = ? limit 1`,
      [email.trim(), password],
    );

    if (!rows.length) {
      return res.status(401).json({ message: 'Credenciais invalidas' });
    }

    return res.json({ user: rows[0] });
  } catch (err) {
    return sendError(res, err);
  }
};

exports.register = async (req, res) => {
  const { name, email, password, phone, cpf } = req.body || {};

  if (!name || !email || !password || !phone || !cpf) {
    return res.status(400).json({ message: 'Preencha nome, email, senha, telefone e CPF' });
  }

  const user = {
    name: name.trim(),
    email: email.trim(),
    password,
    phone: phone.trim(),
    cpf: cpf.trim(),
  };

  try {
    const [rows] = await db.query(
      `select u.id from ${codeinkDB.users} u
       left join ${codeinkDB.clients} c on c.idCliente = u.id
       where u.email = ? or c.cpfCliente = ?
       limit 1`,
      [user.email, user.cpf],
    );

    if (rows.length) {
      return res.status(409).json({ message: 'E-mail ou CPF ja cadastrado' });
    }

    await db.beginTransaction();

    const [result] = await db.query(
      `insert into ${codeinkDB.users} (email, senha) values (?, ?)`,
      [user.email, user.password],
    );

    await db.query(
      `insert into ${codeinkDB.clients} (idCliente, nomeCliente, numeroCliente, cpfCliente) values (?, ?, ?, ?)`,
      [result.insertId, user.name, user.phone, user.cpf],
    );

    await db.commit();

    return res.status(201).json({
      user: { id: result.insertId, name: user.name, email: user.email, phone: user.phone, cpf: user.cpf },
    });
  } catch (err) {
    try {
      await db.rollback();
    } catch (_) {
      // Ignora rollback fora de transacao.
    }
    return sendError(res, err);
  }
};
