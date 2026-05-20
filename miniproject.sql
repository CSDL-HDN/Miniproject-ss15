CREATE DATABASE mini_social_network;
USE mini_social_network;

-- TABLE USERS
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- TABLE POSTS
CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_posts_user
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
) ENGINE=InnoDB;

-- TABLE COMMENTS
CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT NOT NULL,
    user_id INT NOT NULL,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_comments_post
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE,

    CONSTRAINT fk_comments_user
    FOREIGN KEY (user_id)
    REFERENCES users(user_id)
) ENGINE=InnoDB;

-- TABLE LIKES
CREATE TABLE likes (
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    post_id INT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_like UNIQUE(user_id, post_id),

    CONSTRAINT fk_likes_user
    FOREIGN KEY (user_id)
    REFERENCES users(user_id),

    CONSTRAINT fk_likes_post
    FOREIGN KEY (post_id)
    REFERENCES posts(post_id)
    ON DELETE CASCADE
) ENGINE=InnoDB;

-- TABLE FRIENDS
CREATE TABLE friends (
    friendship_id INT PRIMARY KEY AUTO_INCREMENT,

    user_id INT NOT NULL,
    friend_id INT NOT NULL,

    status ENUM('pending','accepted') DEFAULT 'pending',

    smaller_id INT AS (LEAST(user_id, friend_id)) STORED,
    larger_id INT AS (GREATEST(user_id, friend_id)) STORED,

    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_self_friend
    CHECK (user_id <> friend_id),

    CONSTRAINT uq_friend_pair
    UNIQUE(smaller_id, larger_id),

    FOREIGN KEY (user_id)
    REFERENCES users(user_id),

    FOREIGN KEY (friend_id)
    REFERENCES users(user_id)
) ENGINE=InnoDB;

-- TRIGGER LIKE INSERT
DELIMITER $$

CREATE TRIGGER trg_like_insert
AFTER INSERT ON likes
FOR EACH ROW
BEGIN

    UPDATE posts
    SET like_count = like_count + 1
    WHERE post_id = NEW.post_id;

END$$

DELIMITER ;

-- TRIGGER LIKE DELETE
DELIMITER $$

CREATE TRIGGER trg_like_delete
AFTER DELETE ON likes
FOR EACH ROW
BEGIN

    UPDATE posts
    SET like_count = like_count - 1
    WHERE post_id = OLD.post_id;

END$$

DELIMITER ;

-- TRIGGER COMMENT INSERT
DELIMITER $$

CREATE TRIGGER trg_comment_insert
AFTER INSERT ON comments
FOR EACH ROW
BEGIN

    UPDATE posts
    SET comment_count = comment_count + 1
    WHERE post_id = NEW.post_id;

END$$

DELIMITER ;

-- TRIGGER COMMENT DELETE
DELIMITER $$

CREATE TRIGGER trg_comment_delete
AFTER DELETE ON comments
FOR EACH ROW
BEGIN

    UPDATE posts
    SET comment_count = comment_count - 1
    WHERE post_id = OLD.post_id;

END$$

DELIMITER ;

-- STORED PROCEDURE REGISTER
DELIMITER $$

CREATE PROCEDURE sp_register_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN

    IF EXISTS (
        SELECT 1
        FROM users
        WHERE username = p_username
    )
    THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username already exists';
    END IF;

    INSERT INTO users(username, password, email)
    VALUES(p_username, SHA2(p_password, 256), p_email);

END$$

DELIMITER ;

-- STORED PROCEDURE CREATE POST
DELIMITER $$

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN

    INSERT INTO posts(user_id, content)
    VALUES(p_user_id, p_content);

END$$

DELIMITER ;

-- STORED PROCEDURE DELETE USER
DELIMITER $$

CREATE PROCEDURE sp_delete_user(
    IN p_user_id INT
)
BEGIN

    START TRANSACTION;

    DELETE FROM likes
    WHERE user_id = p_user_id;

    DELETE FROM comments
    WHERE user_id = p_user_id;

    DELETE FROM friends
    WHERE user_id = p_user_id
    OR friend_id = p_user_id;

    DELETE FROM posts
    WHERE user_id = p_user_id;

    DELETE FROM users
    WHERE user_id = p_user_id;

    COMMIT;

END$$

DELIMITER ;

CREATE VIEW view_user_profile AS
SELECT
    user_id,
    username,
    email,
    created_at
FROM users;

-- FULLTEXT SEARCH
ALTER TABLE posts
ADD FULLTEXT(content);