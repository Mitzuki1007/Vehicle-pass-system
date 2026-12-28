SET NAMES utf8mb4;
USE mechglad_db;
-- 1. SELECT + WHERE
-- Непрочитанные сообщения Иванова
SELECT message FROM notification WHERE recipient_id=1 AND is_read=0;
-- Машина на КПП
SELECT * FROM vehicle WHERE plate_number='А123ВС77';
-- Правила для гостей
SELECT * FROM configuration WHERE visitor_type_id=2;
-- Действующие пропуска на момент проверки
SELECT id,vehicle_id FROM pass_request WHERE status_id=7
 AND '2026-12-12 10:00' BETWEEN valid_from AND valid_to;

-- 2. DELETE + WHERE
START TRANSACTION;
-- Очистка прочитанных сообщений
DELETE FROM notification WHERE id=1 AND is_read=1;
SELECT ROW_COUNT() AS deleted_messages;
-- Удаление неиспользуемого автомобиля
DELETE FROM vehicle WHERE id=6 AND NOT EXISTS
 (SELECT 1 FROM pass_request WHERE vehicle_id=6);
SELECT ROW_COUNT() AS deleted_vehicles;
-- Удаление отклонённой заявки с зависимыми данными
DELETE FROM pass_request WHERE id=4 AND status_id=5;
SELECT ROW_COUNT() AS deleted_requests;
-- Снятие лимита срока для сотрудников
DELETE FROM configuration WHERE visitor_type_id=1 AND rule_type='MAX_DAYS';
SELECT ROW_COUNT() AS deleted_limits;
ROLLBACK;

-- 3. UPDATE + WHERE
START TRANSACTION;
-- Отметка о прочтении
UPDATE notification SET is_read=1,read_at='2026-12-12 10:01' WHERE id=2 AND is_read=0;
SELECT ROW_COUNT() AS read_messages;
-- Уточнение модели
UPDATE vehicle SET car_model='Kia Rio X' WHERE id=2;
SELECT ROW_COUNT() AS corrected_models;
-- Изменение срока для подрядчиков
UPDATE configuration SET rule_value='45' WHERE visitor_type_id=3 AND rule_type='MAX_DAYS';
SELECT ROW_COUNT() AS changed_rules;
-- Отмена заявки автором
SET @actor_id=1;
UPDATE pass_request SET status_id=6,updated_at='2026-12-12 10:02'
 WHERE id=5 AND requester_id=1 AND status_id=2;
SELECT ROW_COUNT() AS cancelled_requests;
SET @actor_id=NULL;
ROLLBACK;

-- 4. ORDER BY
SELECT id,event_type,event_at FROM access_event ORDER BY event_at DESC,id DESC LIMIT 3;
SELECT display_name FROM users ORDER BY display_name;
SELECT id,valid_to FROM pass_request WHERE status_id=7 ORDER BY valid_to;
SELECT id,message FROM notification ORDER BY is_read,created_at DESC,id DESC;

-- 5. INNER JOIN
SELECT u.login,r.name FROM users u INNER JOIN role r ON r.id=u.role_id;
SELECT p.id,s.name FROM pass_request p INNER JOIN request_status s ON s.id=p.status_id;
SELECT t.name,c.rule_value FROM configuration c INNER JOIN visitor_type t
 ON t.id=c.visitor_type_id WHERE c.rule_type='MAX_DAYS';
SELECT a.request_id,u.display_name,a.decision FROM approval a
 INNER JOIN users u ON u.id=a.approver_id;

-- 6. LEFT JOIN
-- Автомобили без заявок
SELECT v.plate_number FROM vehicle v LEFT JOIN pass_request p ON p.vehicle_id=v.id WHERE p.id IS NULL;
-- Заявки без решения
SELECT p.id FROM pass_request p LEFT JOIN approval a ON a.request_id=p.id WHERE a.id IS NULL;
-- Пользователи без уведомлений
SELECT u.login FROM users u LEFT JOIN notification n ON n.recipient_id=u.id WHERE n.id IS NULL;
-- Статусы без текущих заявок
SELECT s.name FROM request_status s LEFT JOIN pass_request p ON p.status_id=s.id WHERE p.id IS NULL;

-- 7. GROUP BY
SELECT recipient_id,COUNT(*) AS unread FROM notification WHERE is_read=0 GROUP BY recipient_id;
SELECT request_id,MIN(event_at) AS first_event,MAX(event_at) AS last_event
 FROM access_event GROUP BY request_id;
SELECT visitor_type_id,AVG(TIMESTAMPDIFF(MINUTE,valid_from,valid_to))/60 AS avg_hours
 FROM pass_request GROUP BY visitor_type_id;
SELECT approval_stage,SUM(decision='APPROVED') AS approved FROM approval GROUP BY approval_stage;

-- 8. HAVING
SELECT requester_id,COUNT(*) AS total FROM pass_request GROUP BY requester_id HAVING COUNT(*)>1;
SELECT request_id,COUNT(*) AS stages FROM approval GROUP BY request_id HAVING COUNT(*)=2;
SELECT recipient_id,COUNT(*) AS unread FROM notification WHERE is_read=0
 GROUP BY recipient_id HAVING COUNT(*)>=2;
-- Незакрытые въезды
SELECT request_id,SUM(event_type='ENTRY')-SUM(event_type='EXIT') AS balance
 FROM access_event GROUP BY request_id HAVING balance>0;

-- 9. JOIN трёх и более таблиц
-- Реестр заявок
SELECT p.id,v.plate_number,v.car_model,s.name AS status,u.display_name
 FROM pass_request p JOIN vehicle v ON v.id=p.vehicle_id
 JOIN request_status s ON s.id=p.status_id JOIN users u ON u.id=p.requester_id ORDER BY p.id;
-- Журнал КПП
SELECT e.event_at,e.event_type,v.plate_number,u.display_name AS guard_name
 FROM access_event e JOIN pass_request p ON p.id=e.request_id
 JOIN vehicle v ON v.id=p.vehicle_id LEFT JOIN users u ON u.id=e.guard_id ORDER BY e.event_at;
-- Очередь службы безопасности
SELECT p.id,t.name,v.plate_number FROM pass_request p
 JOIN visitor_type t ON t.id=p.visitor_type_id JOIN vehicle v ON v.id=p.vehicle_id
 JOIN request_status s ON s.id=p.status_id WHERE s.code='SECURITY_CHECK';
-- История согласования подрядчика
SELECT h.changed_at,s.name,COALESCE(u.display_name,'Система или удалённый пользователь') AS actor
 FROM request_status_history h JOIN request_status s ON s.id=h.new_status_id
 LEFT JOIN users u ON u.id=h.changed_by WHERE h.request_id=3 ORDER BY h.changed_at,h.history_id;
