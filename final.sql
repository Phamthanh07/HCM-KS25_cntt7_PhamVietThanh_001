create database logistics_db;

use logistics_db;

create table shippers (
driver_id int primary key,
full_name varchar(50) not null,
phone_number varchar(50) unique,
license_type varchar (50),
rating decimal (2,1) default 5.0
);

create table vehicle_details (
vehicle_id int primary key,
driver_id int,
lincense_plate varchar(50) unique,
vehicle_type varchar (50),
max_payload int,
constraint ck_vehicle_type check (vehicle_type in ('Truck','Motorbike','Container')),
constraint ck_maxpayload check (max_payload > 0)
);

create table shipments (
shipment_id int primary key,
product_name varchar(50) not null,
actual_weight decimal(10,1),
shipment_value int not null,
shipment_status varchar(50),
constraint ck_actual_weight check (actual_weight > 0),
constraint ck_shipment_status check (shipment_status in ('In transit','Delivered','Returned'))
);

create table delivery_orders (
order_id int primary key,
shipment_id int,
driver_id int,
vehicle_id int,
assigned_time datetime default current_timestamp,
shipping_fee int not null,
order_status varchar(50),
constraint ck_order_status check (order_status in ('Pending','Processing','Finished','Cancelled')),
foreign key (shipment_id) references shipments(shipment_id),
foreign key (driver_id) references shippers(driver_id),
foreign key (vehicle_id) references vehicle_details(vehicle_id)
);

create table delivery_log (
log_id int primary key auto_increment,
order_id int,
current_location varchar(255) not null,
log_time datetime,
note text,
foreign key (order_id) references delivery_orders(order_id)
);

insert into shippers (driver_id,full_name,phone_number,license_type,rating)
values
(1,'Nguyen Van A','0901234567','C',4.8),
(2,'Tran Thi Binh','091234678','A2',5.0),
(3,'Le Hoang Nam','0983456789','FC',4.2),
(4,'Pham Minh Duc','0354567890','B2',4.9),
(5,'Hoang Quoc Viet','0775678901','C',4.7);

insert into vehicle_details (vehicle_id,driver_id,lincense_plate,vehicle_type,max_payload)
values 
(101,1,'29C-123.45','Truck',3500),
(102,2,'59A-888.88','Motorbike',500),
(103,3,'15R-999.99','Container',32000),
(104,4,'30F-111.22','Truck',1500),
(105,5,'43C-444.55','Truck',5000);

insert into shipments (shipment_id,product_name,actual_weight,shipment_value,shipment_status)
values 
(5001,'Smart TV Samsung 55 inch',25.5,15000000,'In transit'),
(5002,'Laptop Dell XPS',2.0,35000000,'Delivered'),
(5003,'Máy nén khí công nghiệp',450.0,120000000,'In transit'),
(5004,'Thùng trái cây',115.0,2500000,'Returned'),
(5005,'Máy giặt LG Inverter',70.0,9500000,'In transit');

insert into delivery_orders (order_id,shipment_id,driver_id,vehicle_id,assigned_time,shipping_fee,order_status)
values
(9001,5001,1,101,'2024-05-20 08:00:00',2000000,'Processing'),
(9002,5002,2,102,'2024-05-20 09:30:00',3500000,'Finished'),
(9003,5003,3,103,'2024-05-20 10:15;00',2500000,'Processing'),
(9004,5004,4,104,'2024-05-21 07:00:00',1500000,'Finished'),
(9005,5005,5,105,'2024-05-21 08:45:00',2500000,'Pending');

insert into delivery_log (log_id,order_id,current_location,log_time,note)
values
(1,9001,'Kho tổng (hà nội)','2024-05-20 08:15:00','Rời kho'),
(2,9001,'Trạm thu phí phủ lý','2024-05-20 10:00:00','Đang giao'),
(3,9002,'Quận 1 TP.HCM','2024-05-20 10:30:00','Đã đến điểm đích'),
(4,9003,'Cảng hải phòng','2024-05-21 11:00:00','Rời kho'),
(5,9004,'Kho hoàn hàng(Đà nẵng)','2024-05-21 14:00:00','Đã nhập kho hàng');

set sql_safe_updates = 0;
update delivery_orders d
join shipments s on d.shipment_id = s.shipment_id
set shipping_fee = shipping_fee * 1.1
where order_status = 'Finished' and actual_weight > 100;

delete from delivery_log where log_time < '2024-05-21';

select 
vehicle_id,
vehicle_type,
max_payload
from vehicle_details
where vehicle_type > 5000 or vehicle_type = 'Container';

select
full_name,phone_number,rating 
from shippers where rating between 4.5 and 5.0 and phone_number like '090%';

select shipment_id,product_name,actual_weight,shipment_value,shipment_status
from Shipments
order by shipment_value desc
limit 2 offset 2;

select 
s.full_name,
sh.shipment_id,
sh.product_name,
d.shipping_fee,
d.assigned_time
from delivery_orders d
join Shippers s on s.driver_id = d.driver_id
join Shipments sh on sh.shipment_id = d.shipment_id;

select 
s.full_name,
sum(d.shipping_fee) as 'tong phi van chuyen'
from delivery_orders d
join Shippers s on s.driver_id = d.driver_id
where order_status = 'Finished'
group by s.driver_id,s.full_name
having sum(d.shipping_fee) > 3000000;

select driver_id,full_name,phone_number,rating from Shippers where rating = (select max(rating) from Shippers);

create index idx_shipment_status_value
on Shipments (shipment_value,shipment_status);

create view vw_driver_performance as 
select
s.full_name,
sum(sh.shipment_id) as 'tong so don da nhan',
sum(d.shipping_fee) as 'tong so doanh thu phi van chuyen'
from delivery_orders d
join shippers s on s.driver_id = d.driver_id
join shipments sh on sh.shipment_id = d.shipment_id
where order_status <> 'Cancelled';

delimiter $$
create trigger trg_after_delivery_finish
after update on delivery_orders
for each row
begin
if new.order_status = 'Finished' and old.order_status <> 'Finished' then
insert into delivery_log (current_location,log_time,note)
values 
('Destination Point',now(),'Delivery completed succesfully');
end if;
end$$
delimiter ;

delimiter $$
create trigger trg_update_driver_rating
after update on delivery_orders
for each row
begin
if new.order_status = 'Finished' and order_status <> 'Finished' then
update shippers
set rating = least(rating + 0.1,5.0)
end if;
end$
delimiter ;



