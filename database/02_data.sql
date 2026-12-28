SET NAMES utf8mb4;
USE mechglad_db;
START TRANSACTION;

INSERT INTO role (code, name, description) VALUES
('EMPLOYEE', 'Сотрудник', 'Создание и просмотр своих заявок на пропуск'),
('MANAGER', 'Руководитель', 'Согласование и отклонение заявок подчинённых'),
('SECURITY', 'Служба безопасности', 'Проверка заявок гостей и подрядчиков'),
('GUARD', 'Охранник (КПП)', 'Поиск авто по гос. номеру и фиксация въезда/выезда'),
('ADMIN', 'Администратор системы', 'Управление пользователями и правилами согласования');

INSERT INTO users (login, password_hash, display_name, role_id) VALUES
('ivanov_ii', 'hash_pass_12345678', 'Иванов Иван Иванович', 1),
('petrova_ea', 'hash_pass_87654321', 'Петрова Елена Алексеевна', 1),
('sidorov_av', 'hash_pass_manager1', 'Сидоров Алексей Викторович', 2),
('kuznetsova_ov', 'hash_pass_sec12345', 'Кузнецова Ольга Владимировна', 3),
('smirnov_ds', 'hash_pass_guard123', 'Смирнов Дмитрий Сергеевич', 4),
('admin_sys', 'hash_pass_admin999', 'Администратор Системы', 5);

INSERT INTO vehicle (plate_number, car_model) VALUES
('А123ВС77', 'Toyota Camry'),
('В456ЕК99', 'Kia Rio'),
('Е789МН199', 'Hyundai Solaris'),
('К321ОР777', 'Lada Vesta'),
('М654ТУ50', 'Volkswagen Polo'),
('О987ХУ97', 'GAZelle Next');

INSERT INTO visitor_type (code, name, description) VALUES
('EMPLOYEE', 'Сотрудник', 'Личный автомобиль штатного сотрудника'),
('GUEST', 'Гость', 'Разовый визит посетителя на территорию'),
('CONTRACTOR', 'Подрядчик', 'Транспорт подрядной или сервисной организации');

INSERT INTO request_status (code, name, is_final) VALUES
('DRAFT', 'Черновик', FALSE),
('APPROVAL', 'На согласовании', FALSE),
('SECURITY_CHECK', 'На проверке СБ', FALSE),
('APPROVED', 'Одобрена', FALSE),
('REJECTED', 'Отклонена', TRUE),
('CANCELLED', 'Отменена', TRUE),
('ACTIVE', 'Активна', FALSE),
('EXPIRED', 'Истекла', TRUE);

INSERT INTO status_transition (from_status_id, to_status_id) VALUES
(1,2),(1,6),(2,3),(2,4),(2,5),(2,6),(3,4),(3,5),(3,6),
(4,7),(4,6),(7,8),(7,6);

INSERT INTO configuration (visitor_type_id, rule_type, rule_value) VALUES
(1, 'REQUIRE_SECURITY', 'false'),
(1, 'MAX_DAYS', '365'),
(2, 'REQUIRE_SECURITY', 'true'),
(2, 'MAX_DAYS', '1'),
(3, 'REQUIRE_SECURITY', 'true'),
(3, 'MAX_DAYS', '30');

INSERT INTO pass_request (requester_id, vehicle_id, visitor_type_id, status_id, valid_from, valid_to, created_at, updated_at) VALUES
(1, 1, 1, 1, '2026-12-10 08:00:00', '2027-12-10 08:00:00', '2026-12-09 08:00', '2026-12-09 08:00'),
(2, 2, 2, 1, '2026-12-12 09:00:00', '2026-12-12 18:00:00', '2026-12-09 08:00', '2026-12-09 08:00'),
(1, 3, 3, 1, '2026-12-11 08:00:00', '2026-12-25 20:00:00', '2026-12-09 08:00', '2026-12-09 08:00'),
(2, 4, 2, 1, '2026-12-11 10:00:00', '2026-12-11 15:00:00', '2026-12-09 08:00', '2026-12-09 08:00'),
(1, 5, 1, 1, '2026-12-15 08:00:00', '2026-12-16 20:00:00', '2026-12-09 08:00', '2026-12-09 08:00');

-- Срез на 12 декабря 2026 года, 10:00.
SET @actor_id=1;
UPDATE pass_request SET status_id=2, updated_at='2026-12-09 08:10' WHERE id IN (1,3,5);
SET @actor_id=2;
UPDATE pass_request SET status_id=2, updated_at='2026-12-09 08:10' WHERE id IN (2,4);
SET @actor_id=3;
UPDATE pass_request SET status_id=4, updated_at='2026-12-09 09:00' WHERE id=1;
UPDATE pass_request SET status_id=3, updated_at='2026-12-09 09:00' WHERE id IN (2,3);
UPDATE pass_request SET status_id=5, updated_at='2026-12-09 09:00' WHERE id=4;
SET @actor_id=4;
UPDATE pass_request SET status_id=4, updated_at='2026-12-09 10:00' WHERE id=3;
SET @actor_id=NULL;
UPDATE pass_request SET status_id=7, updated_at=valid_from WHERE id IN (1,3);

INSERT INTO approval (request_id, approver_id, approval_stage, decision, decided_at, comment) VALUES
(1, 3, 'MANAGER', 'APPROVED', '2026-12-09 09:00', 'Согласовано для сотрудника отдела'),
(2, 3, 'MANAGER', 'APPROVED', '2026-12-09 09:00', 'Передано на проверку в СБ'),
(3, 3, 'MANAGER', 'APPROVED', '2026-12-09 09:00', 'Работы по договору подряда'),
(3, 4, 'SECURITY', 'APPROVED', '2026-12-09 10:00', 'Данные водителя проверены'),
(4, 3, 'MANAGER', 'REJECTED', '2026-12-09 09:00', 'Не указана цель визита');

INSERT INTO access_event (request_id, guard_id, event_type, event_at) VALUES
(1, 5, 'ENTRY', '2026-12-11 08:15:00'),
(1, 5, 'EXIT',  '2026-12-11 17:45:00'),
(3, 5, 'ENTRY', '2026-12-11 09:10:00'),
(3, 5, 'EXIT',  '2026-12-11 16:20:00'),
(1, 5, 'ENTRY', '2026-12-12 08:05:00');

INSERT INTO notification (recipient_id, request_id, message, created_at, is_read, read_at) VALUES
(1, 1, 'Ваша заявка №1 одобрена руководителем', '2026-12-09 10:05', TRUE, '2026-12-10 10:00:00'),
(2, 2, 'Ваша заявка №2 передана в службу безопасности', '2026-12-09 10:05', FALSE, NULL),
(1, 3, 'Ваша заявка №3 полностью согласована', '2026-12-09 10:05', TRUE, '2026-12-11 07:50:00'),
(2, 4, 'Ваша заявка №4 отклонена руководителем', '2026-12-09 10:05', FALSE, NULL),
(1, 5, 'Заявка №5 создана и ожидает согласования', '2026-12-09 10:05', FALSE, NULL);
COMMIT;
