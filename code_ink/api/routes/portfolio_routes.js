const router = require('express').Router();
const controller = require('../controllers/portfolio_controller');

router.get('/', controller.list);
router.post('/', controller.create);
router.patch('/:id', controller.update);
router.delete('/:id', controller.remove);

module.exports = router;
