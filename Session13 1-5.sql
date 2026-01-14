create database session13;

use session13;

-- Bài 1:
create table users(
	user_id int primary key auto_increment,
    username VARCHAR(50) UNIQUE NOT NULL,
    email varchar(100) UNIQUE NOT NULL,
    created_at DATE ,
    follower_count INT DEFAULT 0,
    post_count INT DEFAULT 0
);

create table posts(
	post_id INT primary key auto_increment,
    user_id INT,
    content TEXT,
    created_at datetime,
    like_count int default 0,
    foreign key(user_id) references users(user_id) ON DELETE CASCADE
);

INSERT INTO users (username, email, created_at) VALUES
('alice', 'alice@example.com', '2025-01-01'),
('bob', 'bob@example.com', '2025-01-02'),
('charlie', 'charlie@example.com', '2025-01-03');

delimiter $$
create trigger create_count 
after insert on posts
for each row 
	begin 
		update users
        set post_count = post_count+1
        where user_id=new.user_id ;
    end $$

create trigger delete_count 
after delete on posts
for each row 
	begin 
		update users 
        set post_count = post_count-1
        where user_id=old.user_id 
        and post_count >0;
    end $$

delimiter ;

INSERT INTO posts (user_id, content, created_at) VALUES
(1, 'Hello world from Alice!', '2025-01-10 10:00:00'),
(1, 'Second post by Alice', '2025-01-10 12:00:00'),
(2, 'Bob first post', '2025-01-11 09:00:00'),
(3, 'Charlie sharing thoughts', '2025-01-12 15:00:00');

SELECT * FROM users;

delete from posts where post_id = 2;

-- Bài 2:
create table likes (
	like_id INT PRIMARY KEY auto_increment,
    user_id int,
    post_id int, 
    liked_at Datetime,
    foreign key (user_id) references Users(user_id) on delete cascade,
    foreign key (post_id) references Posts(post_id) on delete cascade
);

INSERT INTO likes (user_id, post_id, liked_at) VALUES
(2, 1, '2025-01-10 11:00:00'),
(3, 1, '2025-01-10 13:00:00'),
(1, 3, '2025-01-11 10:00:00'),
(3, 4, '2025-01-12 16:00:00');
 
 delimiter $$
create trigger upadate_like 
after insert on likes
for each row 
	begin 
		update posts
        set like_count = like_count+1
        where post_id=new.post_id ;
    end $$
    
create trigger delete_like 
after DELETE on likes
for each row 
	begin 
		update posts
        set like_count = like_count-1
        where post_id=old.post_id 
        and like_Count>0;
    end $$
delimiter ;

create view user_statistics 
as 
select u.user_id,u.username,u.post_count,sum(p.like_count) as total_likes
from users u 
join posts p on u.user_id=p.user_id
group by u.user_id,u.username,u.post_count;

INSERT INTO likes (user_id, post_id, liked_at) VALUES (2, 4, NOW());
SELECT * FROM posts WHERE post_id = 4;
SELECT * FROM user_statistics;

DELETE FROM likes
WHERE user_id = 2 AND post_id = 1;

-- Bài 3:
 Delimiter $$
 create trigger like_before_insert
 before insert on likes 
 for each row
 begin
 declare post_owner int;
 
 select user_id into post_owner 
 from posts 
 where post_id = new.post_id;
 
 if post_owner=new.user_id then 
 signal sqlstate '45000'
 set message_text ='user không được like bài viết của chính minh';
 end if; 
 end $$
 
CREATE TRIGGER trg_likes_after_update
AFTER UPDATE ON likes
FOR EACH ROW
BEGIN
    IF OLD.post_id <> NEW.post_id THEN
        -- Giảm like_count post cũ
        UPDATE posts
        SET like_count = like_count - 1
        WHERE post_id = OLD.post_id
          AND like_count > 0;
        -- Tăng like_count post mới
        UPDATE posts
        SET like_count = like_count + 1
        WHERE post_id = NEW.post_id;

    END IF;
END$$

DELIMITER ;
-- Bài 4:
CREATE TABLE post_history (
    history_id INT AUTO_INCREMENT PRIMARY KEY,
    post_id INT NOT NULL,
    old_content TEXT,
    new_content TEXT,
    changed_at DATETIME,
    changed_by_user_id INT,

    CONSTRAINT fk_history_post
        FOREIGN KEY (post_id) REFERENCES posts(post_id)
        ON DELETE CASCADE
);

DELIMITER $$

CREATE TRIGGER trg_posts_before_update_history
BEFORE UPDATE ON posts
FOR EACH ROW
BEGIN
    IF OLD.content <> NEW.content THEN
        INSERT INTO post_history (
            post_id,
            old_content,
            new_content,
            changed_at,
            changed_by_user_id
        )
        VALUES (
            OLD.post_id,
            OLD.content,
            NEW.content,
            NOW(),
            OLD.user_id
        );
    END IF;
END$$

CREATE TRIGGER trg_posts_after_delete_log
AFTER DELETE ON posts
FOR EACH ROW
BEGIN
    INSERT INTO post_history (
        post_id,
        old_content,
        new_content,
        changed_at,
        changed_by_user_id
    )
    VALUES (
        OLD.post_id,
        OLD.content,
        NULL,
        NOW(),
        OLD.user_id
    );
END$$
DELIMITER ;

-- Bài 5:
DELIMITER $$

CREATE PROCEDURE add_user(
    IN p_username VARCHAR(100),
    IN p_email VARCHAR(255),
    IN p_created_at DATETIME
)
BEGIN
    INSERT INTO users(username, email, created_at)
    VALUES (p_username, p_email, p_created_at);
END$$

CREATE TRIGGER trg_users_before_insert_validate
BEFORE INSERT ON users
FOR EACH ROW
BEGIN
    -- Kiểm tra email có @ và .
    IF NEW.email NOT LIKE '%@%.%' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email khong hop le (phai chua @ va .)';
    END IF;

    -- Kiểm tra username chỉ gồm chữ, số, _
    IF NEW.username NOT REGEXP '^[A-Za-z0-9_]+$' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Username chi duoc chua chu, so va dau gach duoi';
    END IF;
END$$

DELIMITER ;
CALL add_user('bad$user!', 'bad@example.com', NOW());
SELECT * FROM users;

