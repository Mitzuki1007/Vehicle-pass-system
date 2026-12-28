SET NAMES utf8mb4;
USE mechglad_db;
DELIMITER //
CREATE PROCEDURE verify_pass_demo()
BEGIN
 DECLARE err INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
   ROLLBACK;
   RESIGNAL;
 END;
 SET @actor_id=NULL;
 START TRANSACTION;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1062 SET err=1062;
   INSERT INTO status_transition VALUES (1,2);
 END;
 IF err<>1062 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL PK'; END IF;
 SELECT 'PK' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1062 SET err=1062;
   UPDATE vehicle SET plate_number='А123ВС77' WHERE id=2;
 END;
 IF err<>1062 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL UNIQUE'; END IF;
 SELECT 'UNIQUE' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1048 SET err=1048;
   UPDATE users SET login=NULL WHERE id=1;
 END;
 IF err<>1048 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL NOT NULL'; END IF;
 SELECT 'NOT NULL' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1452 SET err=1452;
   UPDATE users SET role_id=999 WHERE id=1;
 END;
 IF err<>1452 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL FK'; END IF;
 SELECT 'FK' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE pass_request SET valid_to=valid_from WHERE id=1;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK dates'; END IF;
 SELECT 'CHECK dates' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE vehicle SET plate_number='X' WHERE id=1;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK plate'; END IF;
 SELECT 'CHECK plate' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE approval SET approval_stage='OTHER' WHERE id=1;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK stage'; END IF;
 SELECT 'CHECK stage' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE approval SET decision='OTHER' WHERE id=1;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK decision'; END IF;
 SELECT 'CHECK decision' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE access_event SET event_type='OTHER' WHERE id=1;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK event'; END IF;
 SELECT 'CHECK event' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   UPDATE notification SET is_read=1 WHERE id=2;
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK read'; END IF;
 SELECT 'CHECK read' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 3819 SET err=3819;
   INSERT INTO status_transition VALUES (1,1);
 END;
 IF err<>3819 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CHECK transition'; END IF;
 SELECT 'CHECK transition' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1451 SET err=1451;
   DELETE FROM users WHERE id=1;
 END;
 IF err<>1451 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL RESTRICT'; END IF;
 SELECT 'RESTRICT' AS test, err AS expected_error, 'OK' AS result;
 SET err=0;
 BEGIN
   DECLARE CONTINUE HANDLER FOR 1452 SET err=1452;
   UPDATE pass_request SET status_id=7 WHERE id=5;
 END;
 IF err<>1452 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL Forbidden transition'; END IF;
 SELECT 'Forbidden transition' AS test, err AS expected_error, 'OK' AS result;

 INSERT INTO notification(recipient_id,request_id,message) VALUES (1,1,'Тест');
 IF NOT EXISTS (SELECT 1 FROM notification WHERE id=LAST_INSERT_ID()
    AND is_read=0 AND read_at IS NULL AND created_at IS NOT NULL)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL DEFAULT'; END IF;
 SELECT 'DEFAULT OK' AS result;
 UPDATE request_status_history SET changed_by=6 WHERE request_id=1 AND new_status_id=7;
 DELETE FROM users WHERE id=6;
 IF ROW_COUNT()<>1 OR NOT EXISTS (SELECT 1 FROM request_status_history WHERE request_id=1 AND new_status_id=7 AND changed_by IS NULL)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL SET NULL'; END IF;
 SELECT 'SET NULL OK' AS result;
 DELETE FROM pass_request WHERE id=3;
 IF ROW_COUNT()<>1 OR EXISTS(SELECT 1 FROM approval WHERE request_id=3)
    OR EXISTS(SELECT 1 FROM access_event WHERE request_id=3)
    OR EXISTS(SELECT 1 FROM notification WHERE request_id=3)
    OR EXISTS(SELECT 1 FROM request_status_history WHERE request_id=3)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='FAIL CASCADE'; END IF;
 SELECT 'CASCADE OK' AS result;
 ROLLBACK;
END//
DELIMITER ;
CALL verify_pass_demo();
DROP PROCEDURE verify_pass_demo;
SELECT VERSION() AS mysql_version, DATABASE() AS db_name,
 (SELECT COUNT(*) FROM pass_request) AS requests,
 (SELECT COUNT(*) FROM request_status_history) AS history_rows,
 (SELECT COUNT(*) FROM access_event WHERE guard_id=5) AS guard_events;
