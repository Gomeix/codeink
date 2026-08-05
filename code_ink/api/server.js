require('dotenv').config();

const cors = require('cors');
const express = require('express');

const authRoutes = require('./routes/auth_routes');
const bookingRoutes = require('./routes/booking_routes');
const portfolioRoutes = require('./routes/portfolio_routes');

const app = express();
const corsOrigin = process.env.CORS_ORIGIN || '*';
const basePort = Number(process.env.PORT) || 3000;

app.use(cors({ origin: corsOrigin }));
app.use(express.json({ limit: '10mb' }));

app.get('/', (_, res) => res.json({ name: 'CodeInk API', status: 'ok' }));
app.use('/auth', authRoutes);
app.use('/bookings', bookingRoutes);
app.use('/portfolio', portfolioRoutes);

const start = (port) => {
  const server = app.listen(port, () => {
    console.log(`CodeInk API on ${port} | CORS ${corsOrigin}`);
  });

  server.on('error', (error) => {
    if (error.code !== 'EADDRINUSE') throw error;
    console.warn(`Porta ${port} em uso, tentando ${port + 1}...`);
    start(port + 1);
  });
};

start(basePort);
