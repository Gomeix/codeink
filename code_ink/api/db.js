const mysql = require('mysql2');

const codeinkDB = mysql.createConnection({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'protoprojeto',
});

codeinkDB.users = 'usuario';
codeinkDB.clients = 'cliente';
codeinkDB.tattooers = 'tatuador';
codeinkDB.booking = 'bookings';
codeinkDB.bookings = codeinkDB.booking;
codeinkDB.portfolio = 'portfolio';

codeinkDB.connect((err) => {
  if (err) {
    console.log('erro ao conectar', err);
  } else {
    console.log('conectado ao MYSQL');
  }
});

module.exports = codeinkDB;
