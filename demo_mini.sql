drop database if exists social_network_db;
create database social_network_db;
use social_network_db;

create table users (
    user_id int auto_increment primary key,
    username varchar(50) not null unique,
    password varchar(255) not null,
    email varchar(100) not null unique,
    status varchar(20) default 'active',
    created_at datetime default current_timestamp
);

create table posts (
    post_id int auto_increment primary key,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (user_id) references users(user_id)
);

create table friends (
    user_id int,
    friend_id int,
    status varchar(20) default 'pending',
    primary key (user_id, friend_id),
    foreign key (user_id) references users(user_id),
    foreign key (friend_id) references users(user_id),
    constraint chk_friends_status check (status in ('pending', 'accepted')),
    constraint chk_no_self_friend check (user_id <> friend_id)
);

create table likes (
    user_id int,
    post_id int,
    primary key (user_id, post_id),
    foreign key (user_id) references users(user_id),
    foreign key (post_id) references posts(post_id)
);

create table comments (
    comment_id int auto_increment primary key,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id)
);

insert into users (username, password, email, status) values
('an_nguyen', 'pass123', 'an@gmail.com', 'active'),
('binh_le', 'pass123', 'binh@gmail.com', 'active'),
('cuong_pham', 'pass123', 'cuong@gmail.com', 'active'),
('dao_trinh', 'pass123', 'dao@gmail.com', 'active'),
('em_tran', 'pass123', 'em@gmail.com', 'inactive');

insert into posts (user_id, content, created_at) values
(1, 'hoc database systems rat thu vi', now()),
(2, 'mysql procedure la mot phan quan trong', date_sub(now(), interval 2 day)),
(3, 'chia se tai lieu ve index va view', date_sub(now(), interval 10 day));

insert into likes (user_id, post_id) values (1, 2), (3, 2), (4, 1);

insert into comments (post_id, user_id, content) values (1, 2, 'rat dong y voi ban');

-- bài 1. hiển thị danh sách người dùng
select * from users;

-- bài 2. hiển thị hồ sơ công khai bằng view
create view vw_public_users as
select user_id, username, created_at from users;

select * from vw_public_users;

-- bài 3. tối ưu tìm kiếm bằng index
create index idx_users_username on users(username);
select * from users where username = 'an_nguyen';

-- bài 4. quản lý bài viết bằng stored procedure
delimiter //
create procedure sp_create_post(in p_user_id int, in p_content text)
begin
    if exists (select 1 from users where user_id = p_user_id) then
        insert into posts(user_id, content) values (p_user_id, p_content);
    else
        select 'loi: nguoi dung khong ton tai' as message;
    end if;
end //
delimiter ;

call sp_create_post(1, 'dang bai viet moi de kiem tra');
select * from posts where user_id = 1;

-- bài 5. hiển thị news feed bằng view (7 ngày gần nhất)
create view vw_recent_posts as
select * from posts 
where created_at >= date_sub(now(), interval 7 day);

select * from vw_recent_posts;

-- bài 6. tối ưu truy vấn bài viết (composite index)
create index idx_posts_user_time on posts(user_id, created_at desc);
select * from posts where user_id = 1 order by created_at desc;

-- bài 7. thống kê hoạt động bằng stored procedure
delimiter //
create procedure sp_count_posts(in p_user_id int, out p_total int)
begin
    select count(*) into p_total from posts where user_id = p_user_id;
end //
delimiter ;

call sp_count_posts(1, @total);
select @total as tong_bai_viet_user_1;

-- bài 8. kiểm soát dữ liệu bằng view with check option
create view vw_active_users as
select * from users where status = 'active'
with check option;

insert into vw_active_users (username, password, email, status) values ('active_user', '123', 'active@gmail.com', 'active');

-- bài 9. quản lý kết bạn bằng stored procedure
delimiter //
create procedure sp_add_friend(in p_user_id int, in p_friend_id int)
begin
    if p_user_id = p_friend_id then
        select 'loi: khong the tu ket ban voi chinh minh' as message;
    else
        insert ignore into friends(user_id, friend_id, status) 
        values (p_user_id, p_friend_id, 'pending');
        select 'gui loi moi ket ban thanh cong' as message;
    end if;
end //
delimiter ;

call sp_add_friend(1, 2);
call sp_add_friend(1, 1); 

-- bài 10. gợi ý bạn bè bằng procedure nâng cao (inout + while)
delimiter //
create procedure sp_suggest_friends(in p_user_id int, inout p_limit int)
begin
    select user_id, username from users 
    where user_id <> p_user_id 
    and user_id not in (select friend_id from friends where user_id = p_user_id)
    limit p_limit;
end //
delimiter ;

set @my_limit = 2;
call sp_suggest_friends(1, @my_limit);

-- bài 11. thống kê tương tác nâng cao (top 5 bài viết nhiều likes)
create view vw_top_posts as
select post_id, count(*) as total_likes
from likes
group by post_id
order by total_likes desc
limit 5;

select * from vw_top_posts;

-- bài 12. quản lý bình luận (procedure + view)
delimiter //
create procedure sp_add_comment(in p_user_id int, in p_post_id int, in p_content text)
begin
    declare user_exists int;
    declare post_exists int;
    
    select count(*) into user_exists from users where user_id = p_user_id;
    select count(*) into post_exists from posts where post_id = p_post_id;
    
    if user_exists > 0 and post_exists > 0 then
        insert into comments(user_id, post_id, content) values (p_user_id, p_post_id, p_content);
        select 'binh luan thanh cong' as message;
    else
        select 'loi: user hoac post khong ton tai' as message;
    end if;
end //
delimiter ;

create view vw_post_comments as
select c.content, u.username, c.created_at, c.post_id
from comments c
join users u on c.user_id = u.user_id;

call sp_add_comment(1, 1, 'bai viet tuyet voi');
select * from vw_post_comments;

-- bài 13. quản lý lượt thích (procedure + view)
delimiter //
create procedure sp_like_post(in p_user_id int, in p_post_id int)
begin
    if not exists (select 1 from likes where user_id = p_user_id and post_id = p_post_id) then
        insert into likes(user_id, post_id) values (p_user_id, p_post_id);
        select 'da thich bai viet' as message;
    else
        select 'loi: ban da thich bai viet nay roi' as message;
    end if;
end //
delimiter ;

create view vw_post_likes as
select post_id, count(*) as total_likes from likes group by post_id;

call sp_like_post(1, 3);
select * from vw_post_likes;

-- bài 14. tìm kiếm người dùng & bài viết
delimiter //
create procedure sp_search_social(in p_option int, in p_keyword varchar(100))
begin
    if p_option = 1 then
        select * from users where username like concat('%', p_keyword, '%');
    elseif p_option = 2 then
        select * from posts where content like concat('%', p_keyword, '%');
    else
        select 'loi: lua chon khong hop le' as message;
    end if;
end //
delimiter ;

call sp_search_social(1, 'an');
call sp_search_social(2, 'database');