const router = require('express').Router();
const controller = require('../controllers/booking_controller');

router.get('/', controller.list);
router.get('/dashboard', controller.dashboard);
router.get('/tattooers', controller.tattooers);
router.get('/feedbacks', controller.feedbacks);
router.get('/client/:userId/completed', controller.completedByClient);
router.get('/client/:userId/active', controller.activeByClient);
router.get('/client/:userId/notifications', controller.notifications);
router.patch('/notifications/:id/read', controller.readNotification);
router.patch('/:id/accept-quote', controller.acceptQuote);
router.post('/', controller.create);
router.post('/:id/feedback', controller.feedback);
router.patch('/:id', controller.update);
router.delete('/:id', controller.remove);

module.exports = router;
