create database social_network;
use social_network;

-- bài 5
create table users (
    user_id int primary key auto_increment,
    username varchar(50) not null,
    posts_count int default 0
);

create table posts (
    post_id int primary key auto_increment,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (user_id) references users(user_id)
);

insert into users (username) values
('Nguyễn Văn An'),
('Trần Thị Bảy');

start transaction;

-- trường hợp thành công: user_id tồn tại
insert into posts (user_id, content)
values (1, 'Bài viết đầu tiên của Nguyễn Văn An');

update users
set posts_count = posts_count + 1
where user_id = 1;

commit;

start transaction;

-- trường hợp lỗi: user_id không tồn tại
insert into posts (user_id, content)
values (999, 'Bài viết lỗi do user không tồn tại');

update users
set posts_count = posts_count + 1
where user_id = 999;

rollback;
select * from users;
select * from posts;

-- bài 6
alter table posts
add column likes_count int default 0;

create table likes (
    like_id int primary key auto_increment,
    post_id int not null,
    user_id int not null,
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id),
    unique key unique_like (post_id, user_id)
);

-- like lần đầu thành công
start transaction;

insert into likes (post_id, user_id)
values (1, 2); 

update posts
set likes_count = likes_count + 1
where post_id = 1;

commit;

-- like lần thứ hai trùng gây lỗi 
start transaction;

insert into likes (post_id, user_id)
values (1, 2); 

update posts
set likes_count = likes_count + 1
where post_id = 1;

rollback;
select * from posts;
select * from likes;

-- bài 7
alter table users
add column following_count int default 0,
add column followers_count int default 0;

create table followers (
    follower_id int not null,
    followed_id int not null,
    primary key (follower_id, followed_id),
    foreign key (follower_id) references users(user_id),
    foreign key (followed_id) references users(user_id)
);

create table follow_log (
    log_id int primary key auto_increment,
    follower_id int,
    followed_id int,
    error_message varchar(255),
    log_time datetime default current_timestamp
);

delimiter //

create procedure sp_follow_user (
    in p_follower_id int,
    in p_followed_id int
)
begin
    declare v_exists_follower int;
    declare v_exists_followed int;
    declare v_already_followed int;

    start transaction;

    -- kiểm tra tồn tại user follower
    select count(*) into v_exists_follower
    from users
    where user_id = p_follower_id;

    -- kiểm tra tồn tại user followed
    select count(*) into v_exists_followed
    from users
    where user_id = p_followed_id;

    -- kiểm tra không tự follow chính mình
    if p_follower_id = p_followed_id then
        insert into follow_log (follower_id, followed_id, error_message)
        values (p_follower_id, p_followed_id, 'Không thể tự follow chính mình');
        rollback;
    elseif v_exists_follower = 0 or v_exists_followed = 0 then
        insert into follow_log (follower_id, followed_id, error_message)
        values (p_follower_id, p_followed_id, 'Một hoặc cả hai user không tồn tại');
        rollback;
    else
        -- kiểm tra đã follow chưa
        select count(*) into v_already_followed
        from followers
        where follower_id = p_follower_id and followed_id = p_followed_id;

        if v_already_followed > 0 then
            insert into follow_log (follower_id, followed_id, error_message)
            values (p_follower_id, p_followed_id, 'Đã follow trước đó');
            rollback;
        else
            -- thêm vào bảng followers
            insert into followers (follower_id, followed_id)
            values (p_follower_id, p_followed_id);

            -- tăng following_count cho follower
            update users
            set following_count = following_count + 1
            where user_id = p_follower_id;

            -- tăng followers_count cho followed
            update users
            set followers_count = followers_count + 1
            where user_id = p_followed_id;

            commit;
        end if;
    end if;
end //

delimiter ;

call sp_follow_user(1, 2);
call sp_follow_user(1, 1);
call sp_follow_user(1, 999);
call sp_follow_user(1, 2);

select * from users;
select * from followers;
select * from follow_log;

-- bài 8
alter table posts
add column comments_count int default 0;

create table comments (
    comment_id int primary key auto_increment,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id)
);

delimiter //

create procedure sp_post_comment (
    in p_post_id int,
    in p_user_id int,
    in p_content text
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    -- thêm bình luận
    insert into comments (post_id, user_id, content)
    values (p_post_id, p_user_id, p_content);

    -- tạo savepoint sau khi insert
    savepoint after_insert;

    -- tăng comments_count 
    update posts
    set comments_count = comments_count + 1
    where post_id = p_post_id;

    -- nếu không lỗi thì commit toàn bộ
    commit;
end //

delimiter ;

-- trường hợp thành công
call sp_post_comment(1, 2, 'Bình luận hợp lệ từ Trần Thị Bảy');
-- trường hợp lỗi
call sp_post_comment(999, 2, 'Bình luận lỗi do post không tồn tại');
select * from posts;
select * from comments;
