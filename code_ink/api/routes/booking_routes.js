const router = require('express').Router();
const controller = require('../controllers/booking_controller');

router.get('/', controller.list);
router.get('/dashboard', controller.dashboard);
router.get('/tattooers', controller.tattooers);
router.post('/', controller.create);
router.patch('/:id', controller.update);
router.delete('/:id', controller.remove);

module.exports = router;
