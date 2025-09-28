create table pan_card_numbers
(pan_number text);


select * 
from pan_card_numbers;

-- Missing Data:
select * 
from pan_card_numbers 
where pan_number is null;


-- Check for duplicates
select  pan_number, count(1) 
from pan_card_numbers 
group by pan_number
having count(1) > 1;


-- Handle leading/trailing space
select * from pan_card_numbers 
where pan_number <> trim(pan_number);



-- correct letter case
select * from pan_card_numbers 
where pan_number
<> upper(pan_number);


-- Cleaned pan numbers
select distinct upper(trim(pan_number)) as pan_number 
from pan_card_numbers 
where pan_number is not null
and trim(pan_number) <> '';

-- user defined function to check if adjacent characters are the same

create or replace function fn_check_adjacent(p_str text)
returns boolean
language plpgsql
as $$
begin
	for i in 1 .. (length(p_str) - 1)
	loop
		if substring(p_str, i, 1) = substring(p_str, i+1, 1)
		then 
			return true;  -- the characters are adjacent
		end if;
	end loop;
	return false; -- none of the characters adjacent to each other were the same
end;
$$

-- select fn_check_adjacent('ZZOHS');
-- function to check it sequential characters are used

create or replace function fn_check_sequential(p_str text)
returns boolean
language plpgsql
as $$
begin
	for i in 1 .. (length(p_str) - 1)
	loop
		if ascii(substring(p_str, i+1, 1)) - ascii(substring(p_str, i, 1)) <> 1
		then
			return false;
		end if;
	end loop;
	return true; -- the string is forming a sequence
end;
$$

-- select fn_check_sequential('abcde');

-- regular expression to validate the pattern or structure of PAN numbers
select * 
from pan_card_numbers
where pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$';


-- Valid and invalid pan categorization
create or replace view vw_valid_invalid_pans
as
with cte_cleaned_pan as
	(
		select distinct upper(trim(pan_number)) as pan_number 
		from pan_card_numbers 
		where pan_number is not null
		and trim(pan_number) <> ''
	),
	cte_valid_pans as 
		(select * from cte_cleaned_pan
		where fn_check_adjacent(pan_number) = false
		and fn_check_sequential(substring(pan_number,1,5)) = false
		and fn_check_sequential(substring(pan_number,6,4)) = false
		and pan_number ~ '^[A-Z]{5}[0-9]{4}[A-Z]$')

select cln.pan_number,
case when vld.pan_number is not null 
			then 'Valid Pan' 
		else 'Invalid Pan' 
	end as status
from cte_cleaned_pan cln
left join cte_valid_pans vld 
on vld.pan_number = cln.pan_number;

select * from vw_valid_invalid_pans;



-- summary report
with cte as
	(select 
	(select count(*) from pan_card_numbers) as total_records,
	count(*) filter (where status = 'Valid Pan') as total_valid_pans,
	count(*) filter (where status = 'Invalid Pan') as total_invalid_pans
	from vw_valid_invalid_pans)
select total_records, total_valid_pans, total_invalid_pans,
(total_records - (total_valid_pans + total_invalid_pans)) as total_missing_pans
from cte;









