const db = require('./db');

const migrations = [
  `CREATE TABLE IF NOT EXISTS bookings (
    id INT NOT NULL AUTO_INCREMENT,
    date DATE NOT NULL,
    time TIME NOT NULL,
    style VARCHAR(100) NOT NULL,
    note TEXT NULL,
    userId INT NULL,
    tattooerId INT NULL,
    value DECIMAL(10, 2) NOT NULL DEFAULT 0,
    cost DECIMAL(10, 2) NOT NULL DEFAULT 0,
    status ENUM('PENDENTE', 'CONFIRMADO', 'CONCLUIDO', 'CANCELADO') NOT NULL DEFAULT 'PENDENTE',
    createdAt TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_bookings_date (date),
    INDEX idx_bookings_user (userId),
    INDEX idx_bookings_tattooer (tattooerId),
    CONSTRAINT fk_bookings_user FOREIGN KEY (userId) REFERENCES usuario(id) ON DELETE SET NULL,
    CONSTRAINT fk_bookings_tattooer FOREIGN KEY (tattooerId) REFERENCES usuario(id) ON DELETE SET NULL
  ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`,
  `CREATE TABLE IF NOT EXISTS portfolio (
    id INT NOT NULL AUTO_INCREMENT,
    tattooerId INT NOT NULL,
    title VARCHAR(120) NOT NULL,
    style VARCHAR(100) NOT NULL,
    image LONGTEXT NOT NULL,
    createdAt TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    INDEX idx_portfolio_tattooer (tattooerId),
    CONSTRAINT fk_portfolio_tattooer FOREIGN KEY (tattooerId) REFERENCES usuario(id) ON DELETE CASCADE
  ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4`,
];

async function migrate() {
  const connection = db.promise();
  try {
    for (const migration of migrations) await connection.query(migration);
    const [tattooerColumn] = await connection.query(
      `select 1 from information_schema.columns
       where table_schema = database() and table_name = 'bookings' and column_name = 'tattooerId'`,
    );
    if (!tattooerColumn.length) {
      await connection.query('alter table bookings add column tattooerId int null after userId');
      await connection.query('alter table bookings add index idx_bookings_tattooer (tattooerId)');
    }
    const [tattooerConstraint] = await connection.query(
      `select 1 from information_schema.table_constraints
       where constraint_schema = database() and table_name = 'bookings'
       and constraint_name = 'fk_bookings_tattooer'`,
    );
    if (!tattooerConstraint.length) {
      await connection.query(
        'alter table bookings add constraint fk_bookings_tattooer foreign key (tattooerId) references usuario(id) on delete set null',
      );
    }
    console.log('Migracoes concluidas.');
  } catch (error) {
    console.error('Erro na migracao:', error.message);
    process.exitCode = 1;
  } finally {
    db.end();
  }
}

migrate();
