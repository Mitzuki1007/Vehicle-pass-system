SET NAMES utf8mb4;
CREATE DATABASE IF NOT EXISTS mechglad_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE mechglad_db;

-- 1. Справочник ролей
CREATE TABLE role (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    PRIMARY KEY (id),
    UNIQUE KEY uq_role_code (code),
    UNIQUE KEY uq_role_name (name)
) ENGINE=InnoDB;

-- 2. Пользователи системы
CREATE TABLE users (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    login VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    display_name VARCHAR(255) NOT NULL,
    role_id BIGINT UNSIGNED NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_users_login (login),
    KEY idx_users_role (role_id),
    CONSTRAINT fk_users_role FOREIGN KEY (role_id) REFERENCES role(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 3. Автомобили
CREATE TABLE vehicle (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    plate_number VARCHAR(20) NOT NULL,
    car_model VARCHAR(100) NOT NULL,
    PRIMARY KEY (id),
    UNIQUE KEY uq_vehicle_plate (plate_number),
    CONSTRAINT chk_vehicle_plate_len CHECK (CHAR_LENGTH(plate_number) BETWEEN 5 AND 15)
) ENGINE=InnoDB;

-- 4. Типы посетителей (сотрудник, гость, подрядчик)
CREATE TABLE visitor_type (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(50) NOT NULL,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    PRIMARY KEY (id),
    UNIQUE KEY uq_visitor_type_code (code),
    UNIQUE KEY uq_visitor_type_name (name)
) ENGINE=InnoDB;

-- 5. Статусы заявок
CREATE TABLE request_status (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(50) NOT NULL,
    is_final BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (id),
    UNIQUE KEY uq_status_code (code),
    UNIQUE KEY uq_status_name (name)
) ENGINE=InnoDB;

-- 6. Конфигурация правил согласования
CREATE TABLE configuration (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    visitor_type_id BIGINT UNSIGNED NOT NULL,
    rule_type VARCHAR(50) NOT NULL,
    rule_value VARCHAR(255) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_config_type_rule (visitor_type_id, rule_type),
    CONSTRAINT fk_config_visitor_type FOREIGN KEY (visitor_type_id) REFERENCES visitor_type(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- 7. Заявки на пропуск
CREATE TABLE pass_request (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    requester_id BIGINT UNSIGNED NOT NULL,
    vehicle_id BIGINT UNSIGNED NOT NULL,
    visitor_type_id BIGINT UNSIGNED NOT NULL,
    status_id BIGINT UNSIGNED NOT NULL,
    valid_from DATETIME NOT NULL,
    valid_to DATETIME NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_request_status (status_id),
    KEY idx_request_vehicle (vehicle_id),
    KEY idx_request_dates (valid_from, valid_to),
    CONSTRAINT fk_request_requester FOREIGN KEY (requester_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT fk_request_vehicle FOREIGN KEY (vehicle_id) REFERENCES vehicle(id) ON DELETE RESTRICT,
    CONSTRAINT fk_request_visitor_type FOREIGN KEY (visitor_type_id) REFERENCES visitor_type(id) ON DELETE RESTRICT,
    CONSTRAINT fk_request_status FOREIGN KEY (status_id) REFERENCES request_status(id) ON DELETE RESTRICT,
    CONSTRAINT chk_request_dates CHECK (valid_from < valid_to)
) ENGINE=InnoDB;

-- 8. Решения по согласованию (руководитель / СБ)
CREATE TABLE approval (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id BIGINT UNSIGNED NOT NULL,
    approver_id BIGINT UNSIGNED NOT NULL,
    approval_stage VARCHAR(30) NOT NULL,
    decision VARCHAR(20) NOT NULL,
    comment TEXT,
    decided_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_approval_stage (request_id, approval_stage),
    CONSTRAINT fk_approval_request FOREIGN KEY (request_id) REFERENCES pass_request(id) ON DELETE CASCADE,
    CONSTRAINT fk_approval_user FOREIGN KEY (approver_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_approval_stage CHECK (approval_stage IN ('MANAGER', 'SECURITY')),
    CONSTRAINT chk_approval_decision CHECK (decision IN ('APPROVED', 'REJECTED'))
) ENGINE=InnoDB;

-- 9. События въезда и выезда на КПП
CREATE TABLE access_event (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    request_id BIGINT UNSIGNED NOT NULL,
    guard_id BIGINT UNSIGNED NOT NULL,
    event_type VARCHAR(10) NOT NULL,
    event_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY idx_event_time (event_at),
    CONSTRAINT fk_event_request FOREIGN KEY (request_id) REFERENCES pass_request(id) ON DELETE CASCADE,
    CONSTRAINT fk_event_guard FOREIGN KEY (guard_id) REFERENCES users(id) ON DELETE RESTRICT,
    CONSTRAINT chk_event_type CHECK (event_type IN ('ENTRY', 'EXIT'))
) ENGINE=InnoDB;

-- 10. Уведомления пользователям
CREATE TABLE notification (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    recipient_id BIGINT UNSIGNED NOT NULL,
    request_id BIGINT UNSIGNED NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    read_at TIMESTAMP NULL DEFAULT NULL,
    CONSTRAINT chk_read CHECK ((is_read=0 AND read_at IS NULL)
        OR (is_read=1 AND read_at IS NOT NULL AND read_at>=created_at)),
    PRIMARY KEY (id),
    KEY idx_notif_recipient (recipient_id, is_read),
    CONSTRAINT fk_notif_recipient FOREIGN KEY (recipient_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_request FOREIGN KEY (request_id) REFERENCES pass_request(id) ON DELETE CASCADE
) ENGINE=InnoDB;
-- 11. Разрешённые переходы
CREATE TABLE status_transition (
    from_status_id BIGINT UNSIGNED NOT NULL,
    to_status_id BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (from_status_id, to_status_id),
    FOREIGN KEY (from_status_id) REFERENCES request_status(id) ON DELETE RESTRICT,
    FOREIGN KEY (to_status_id) REFERENCES request_status(id) ON DELETE RESTRICT,
    CHECK (from_status_id <> to_status_id)
) ENGINE=InnoDB;

-- 12. При создании заявки предыдущего состояния нет.
CREATE TABLE request_status_history (
    history_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    request_id BIGINT UNSIGNED NOT NULL,
    old_status_id BIGINT UNSIGNED NULL,
    new_status_id BIGINT UNSIGNED NOT NULL,
    changed_by BIGINT UNSIGNED NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY idx_history_time (request_id, changed_at, history_id),
    FOREIGN KEY (request_id) REFERENCES pass_request(id) ON DELETE CASCADE,
    FOREIGN KEY (old_status_id) REFERENCES request_status(id) ON DELETE RESTRICT,
    FOREIGN KEY (new_status_id) REFERENCES request_status(id) ON DELETE RESTRICT,
    FOREIGN KEY (changed_by) REFERENCES users(id) ON DELETE SET NULL,
    FOREIGN KEY (old_status_id, new_status_id)
        REFERENCES status_transition(from_status_id, to_status_id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- При изменении статуса приложение задаёт @actor_id в том же соединении.
CREATE TRIGGER log_creation AFTER INSERT ON pass_request FOR EACH ROW
INSERT INTO request_status_history
    (request_id, new_status_id, changed_by, changed_at)
VALUES (NEW.id, NEW.status_id, NEW.requester_id, NEW.created_at);

CREATE TRIGGER log_change AFTER UPDATE ON pass_request FOR EACH ROW
INSERT INTO request_status_history
    (request_id, old_status_id, new_status_id, changed_by, changed_at)
SELECT NEW.id, OLD.status_id, NEW.status_id, @actor_id, NEW.updated_at
WHERE OLD.status_id <> NEW.status_id;
