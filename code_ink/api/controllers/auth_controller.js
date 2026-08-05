const codeinkDB = require('../db');
const db = codeinkDB.promise();
const sendError = (res, err) => {
  console.error(err);
  return res.status(500).json({ message: 'Erro no banco', error: err.message });
};

const userFields = `
  select
    u.id,
    u.nome as name,
    u.email,
    u.telefone as phone,
    u.tipo as role,
    coalesce(c.cpfCliente, '') as cpf
  from ${codeinkDB.users} u
  left join ${codeinkDB.clients} c on c.usuario_id = u.id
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
    cpf: cpf.replace(/\D/g, ''),
  };

  try {
    const [rows] = await db.query(
      `select u.id from ${codeinkDB.users} u
       left join ${codeinkDB.clients} c on c.usuario_id = u.id
       where u.email = ? or c.cpfCliente = ?
       limit 1`,
      [user.email, user.cpf],
    );

    if (rows.length) {
      return res.status(409).json({ message: 'E-mail ou CPF ja cadastrado' });
    }

    await db.beginTransaction();

    const [result] = await db.query(
      `insert into ${codeinkDB.users} (nome, email, senha, telefone, tipo)
       values (?, ?, ?, ?, 'CLIENTE')`,
      [user.name, user.email, user.password, user.phone],
    );

    await db.query(
      `insert into ${codeinkDB.clients} (usuario_id, nomeCliente, numeroCliente, cpfCliente) values (?, ?, ?, ?)`,
      [result.insertId, user.name, user.phone, user.cpf],
    );

    await db.commit();

    return res.status(201).json({
      user: {
        id: result.insertId,
        name: user.name,
        email: user.email,
        phone: user.phone,
        cpf: user.cpf,
        role: 'CLIENTE',
      },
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

exports.createStaff = async (req, res) => {
  const {
    adminId,
    name,
    email,
    password,
    phone,
    role,
    biography,
    mainStyle,
    instagram,
    permissionLevel,
  } = req.body || {};
  const normalizedRole = String(role || '').toUpperCase();

  if (!adminId || !name || !email || !password || !phone) {
    return res.status(400).json({ message: 'Preencha nome, email, senha e telefone' });
  }
  if (!['ADMIN', 'TATUADOR'].includes(normalizedRole)) {
    return res.status(400).json({ message: 'O perfil deve ser ADMIN ou TATUADOR' });
  }
  if (String(password).length < 6) {
    return res.status(400).json({ message: 'A senha deve ter pelo menos 6 caracteres' });
  }

  try {
    const [admins] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'ADMIN' limit 1`,
      [Number(adminId)],
    );
    if (!admins.length) {
      return res.status(403).json({ message: 'Somente administradores podem cadastrar a equipe' });
    }

    const [existing] = await db.query(
      `select id from ${codeinkDB.users} where email = ? limit 1`,
      [email.trim()],
    );
    if (existing.length) {
      return res.status(409).json({ message: 'Este e-mail ja esta cadastrado' });
    }

    await db.beginTransaction();
    const [result] = await db.query(
      `insert into ${codeinkDB.users} (nome, email, senha, telefone, tipo)
       values (?, ?, ?, ?, ?)`,
      [name.trim(), email.trim(), password, phone.trim(), normalizedRole],
    );

    if (normalizedRole === 'ADMIN') {
      const permission = Number.isInteger(Number(permissionLevel))
        ? Number(permissionLevel)
        : 1;
      await db.query(
        'insert into administrador (usuario_id, nivelPermissao) values (?, ?)',
        [result.insertId, permission],
      );
    } else {
      await db.query(
        `insert into ${codeinkDB.tattooers}
         (usuario_id, biografia, estiloPrincipal, instagram)
         values (?, ?, ?, ?)`,
        [
          result.insertId,
          String(biography || '').trim() || null,
          String(mainStyle || '').trim() || null,
          String(instagram || '').trim() || null,
        ],
      );
    }

    await db.commit();
    return res.status(201).json({
      user: {
        id: result.insertId,
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: normalizedRole,
      },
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
