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
    coalesce(u.profileImage, '') as profileImage,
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

exports.updateProfile = async (req, res) => {
  const userId = Number(req.params.id);
  const { name, email, phone, cpf, password, profileImage } = req.body || {};
  const cleanCpf = String(cpf || '').replace(/\D/g, '');
  if (!Number.isInteger(userId) || userId <= 0 || !name || !email || !phone) {
    return res.status(400).json({ message: 'Preencha corretamente nome, e-mail e telefone' });
  }
  if (password && String(password).length < 6) {
    return res.status(400).json({ message: 'A nova senha deve ter pelo menos 6 caracteres' });
  }
  if (String(profileImage || '').length > 900000) {
    return res.status(413).json({ message: 'A foto excede o tamanho permitido' });
  }

  try {
    const [users] = await db.query(
      `select id, tipo as role from ${codeinkDB.users}
       where id = ? and tipo in ('CLIENTE', 'TATUADOR') limit 1`,
      [userId],
    );
    if (!users.length) return res.status(404).json({ message: 'Usuario nao encontrado' });
    const isClient = users[0].role === 'CLIENTE';
    if (isClient && cleanCpf.length !== 11) {
      return res.status(400).json({ message: 'Informe um CPF valido' });
    }

    const [duplicates] = await db.query(
      `select u.id from ${codeinkDB.users} u
       left join ${codeinkDB.clients} c on c.usuario_id = u.id
       where u.id <> ? and (u.email = ? or (? <> '' and c.cpfCliente = ?)) limit 1`,
      [userId, String(email).trim(), cleanCpf, cleanCpf],
    );
    if (duplicates.length) {
      return res.status(409).json({ message: 'E-mail ou CPF ja pertence a outro cadastro' });
    }

    await db.beginTransaction();
    const passwordSql = password ? ', senha = ?' : '';
    const userValues = [
      String(name).trim(),
      String(email).trim(),
      String(phone).trim(),
      String(profileImage || ''),
    ];
    if (password) userValues.push(String(password));
    userValues.push(userId);
    await db.query(
      `update ${codeinkDB.users}
       set nome = ?, email = ?, telefone = ?, profileImage = ?${passwordSql}
       where id = ? and tipo in ('CLIENTE', 'TATUADOR')`,
      userValues,
    );
    if (isClient) {
      await db.query(
        `update ${codeinkDB.clients} set nomeCliente = ?, numeroCliente = ?, cpfCliente = ?
         where usuario_id = ?`,
        [String(name).trim(), String(phone).trim(), cleanCpf, userId],
      );
    }
    await db.commit();

    const [updated] = await db.query(`${userFields} where u.id = ? limit 1`, [userId]);
    return res.json({ user: updated[0] });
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
    profileImage,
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
  if (normalizedRole === 'TATUADOR' && !String(profileImage || '').startsWith('data:image/')) {
    return res.status(400).json({ message: 'A foto do tatuador e obrigatoria' });
  }
  if (String(profileImage || '').length > 900000) {
    return res.status(413).json({ message: 'A foto excede o tamanho permitido' });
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
      `insert into ${codeinkDB.users} (nome, email, senha, telefone, tipo, profileImage)
       values (?, ?, ?, ?, ?, ?)`,
      [
        name.trim(),
        email.trim(),
        password,
        phone.trim(),
        normalizedRole,
        normalizedRole === 'TATUADOR' ? profileImage : null,
      ],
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
        profileImage: normalizedRole === 'TATUADOR' ? profileImage : '',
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

exports.updateStaff = async (req, res) => {
  const tattooerId = Number(req.params.id);
  const { adminId, name, email, phone, password, biography, mainStyle, instagram, profileImage } = req.body || {};
  if (!Number.isInteger(tattooerId) || tattooerId <= 0 || !name || !email || !phone) {
    return res.status(400).json({ message: 'Dados do tatuador invalidos' });
  }
  if (!String(profileImage || '').startsWith('data:image/')) {
    return res.status(400).json({ message: 'A foto do tatuador e obrigatoria' });
  }
  if (String(profileImage || '').length > 900000) {
    return res.status(413).json({ message: 'A foto excede o tamanho permitido' });
  }
  if (password && String(password).length < 6) {
    return res.status(400).json({ message: 'A nova senha deve ter pelo menos 6 caracteres' });
  }
  try {
    const [admins] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'ADMIN' limit 1`,
      [Number(adminId)],
    );
    if (!admins.length) return res.status(403).json({ message: 'Acesso restrito ao administrador' });
    const [tattooers] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'TATUADOR' limit 1`,
      [tattooerId],
    );
    if (!tattooers.length) return res.status(404).json({ message: 'Tatuador nao encontrado' });
    const [duplicate] = await db.query(
      `select id from ${codeinkDB.users} where email = ? and id <> ? limit 1`,
      [String(email).trim(), tattooerId],
    );
    if (duplicate.length) return res.status(409).json({ message: 'Este e-mail ja esta cadastrado' });

    await db.beginTransaction();
    const passwordSql = password ? ', senha = ?' : '';
    const values = [String(name).trim(), String(email).trim(), String(phone).trim(), profileImage];
    if (password) values.push(String(password));
    values.push(tattooerId);
    await db.query(
      `update ${codeinkDB.users}
          set nome = ?, email = ?, telefone = ?, profileImage = ?${passwordSql}
        where id = ? and tipo = 'TATUADOR'`,
      values,
    );
    await db.query(
      `update ${codeinkDB.tattooers}
          set biografia = ?, estiloPrincipal = ?, instagram = ?
        where usuario_id = ?`,
      [
        String(biography || '').trim() || null,
        String(mainStyle || '').trim() || null,
        String(instagram || '').trim() || null,
        tattooerId,
      ],
    );
    await db.commit();
    return res.json({
      user: {
        id: tattooerId,
        name: String(name).trim(),
        email: String(email).trim(),
        phone: String(phone).trim(),
        role: 'TATUADOR',
        profileImage,
        biography: String(biography || '').trim(),
        mainStyle: String(mainStyle || '').trim(),
        instagram: String(instagram || '').trim(),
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

exports.deleteStaff = async (req, res) => {
  const tattooerId = Number(req.params.id);
  const adminId = Number(req.query.adminId);
  if (!Number.isInteger(tattooerId) || tattooerId <= 0) {
    return res.status(400).json({ message: 'Tatuador invalido' });
  }
  try {
    const [admins] = await db.query(
      `select id from ${codeinkDB.users} where id = ? and tipo = 'ADMIN' limit 1`,
      [adminId],
    );
    if (!admins.length) return res.status(403).json({ message: 'Acesso restrito ao administrador' });
    await db.beginTransaction();
    await db.query(`update ${codeinkDB.bookings} set tattooerId = null where tattooerId = ?`, [tattooerId]);
    await db.query(`delete from ${codeinkDB.portfolio} where tattooerId = ?`, [tattooerId]);
    await db.query(`delete from ${codeinkDB.tattooers} where usuario_id = ?`, [tattooerId]);
    const [result] = await db.query(
      `delete from ${codeinkDB.users} where id = ? and tipo = 'TATUADOR'`,
      [tattooerId],
    );
    if (!result.affectedRows) {
      await db.rollback();
      return res.status(404).json({ message: 'Tatuador nao encontrado' });
    }
    await db.commit();
    return res.json({ id: tattooerId });
  } catch (err) {
    try {
      await db.rollback();
    } catch (_) {
      // Ignora rollback fora de transacao.
    }
    return sendError(res, err);
  }
};
