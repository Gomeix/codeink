const router = require('express').Router();
const controller = require('../controllers/auth_controller');

router.post('/login', controller.login);
router.post('/register', controller.register);
router.post('/staff', controller.createStaff);
router.put('/profile/:id', controller.updateProfile);
router.put('/staff/:id', controller.updateStaff);
router.delete('/staff/:id', controller.deleteStaff);

module.exports = router;
