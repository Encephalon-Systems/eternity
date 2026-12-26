% aeterna_dates.pl. Now is Friday 25 December 2026, 21:05; the weekdays and day
% counts were worked out apart from Chronos, by Python's datetime.
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is it?'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is it today?'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What\'s the date?'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is today\'s date?'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Could you tell me what day it is, please?'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Tell me the date.'), some('Today is Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What time is it?'), some('It\'s 21:05.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Do you know what time it is?'), some('It\'s 21:05.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What year is it?'), some('It\'s 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What month is it?'), some('It\'s December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What week is it?'), some('It\'s week 52 of 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is the date next Friday?'), some('That\'s Friday, 1 January 2027 (in 7 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is tomorrow?'), some('That\'s Saturday, 26 December 2026 (tomorrow).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day was yesterday?'), some('That was Thursday, 24 December 2026 (yesterday).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What was the date two weeks ago?'), some('That was Friday, 11 December 2026 (14 days ago).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day will it be in 3 days?'), some('That\'s Monday, 28 December 2026 (in 3 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is it in two weeks?'), some('That\'s Friday, 8 January 2027 (in 14 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day of the week was 5 March 2020?'), some('That was Thursday, 5 March 2020 (2486 days ago).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day was March 5?'), some('That was Thursday, 5 March 2026 (295 days ago).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is March 5?'), some('That\'s Friday, 5 March 2027 (in 70 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is 2027-03-05?'), some('That\'s Friday, 5 March 2027 (in 70 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'When is Christmas?'), some('That\'s Friday, 25 December 2026 (today).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'When is New Year\'s Day?'), some('That\'s Friday, 1 January 2027 (in 7 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is Christmas 2027?'), some('That\'s Saturday, 25 December 2027 (in 365 days).')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days until March 5?'), some('70 days until Friday, 5 March 2027.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days until tomorrow?'), some('1 day until Saturday, 26 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How long until Halloween?'), some('310 days until Sunday, 31 October 2027.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many weeks until March 1st?'), some('9 weeks and 3 days until Monday, 1 March 2027.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days until Christmas?'), some('That\'s today, Friday, 25 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days since Halloween?'), some('55 days since Saturday, 31 October 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days since Monday?'), some('4 days since Monday, 21 December 2026.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days since February 29?'), some('1030 days since Thursday, 29 February 2024.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days are there between 1 May and 10 June?'), some('There are 40 days between Saturday, 1 May 2027 and Thursday, 10 June 2027.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Is 2028 a leap year?'), some('Yes, 2028 is a leap year.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Is 2100 a leap year?'), some('No, 2100 is not a leap year.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Is this a leap year?'), some('No, 2026 is not a leap year.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days are there in February?'), some('February 2026 has 28 days.')).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days does February 2028 have?'), some('February 2028 has 29 days.')).
% Midnight, and the last minute.
expect(aeterna_date_reply(now(date(2026,12,25),0), 'What time is it?'), some('It\'s 00:00.')).
expect(aeterna_date_reply(now(date(2026,12,25),1439), 'What time is it?'), some('It\'s 23:59.')).
% Not Aeterna's to answer from the calendar.
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What time is it in Tokyo?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'When is my birthday?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'When is dinner?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is best for you?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'When was Hamlet written?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is a day?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is Friday?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How long is a whale?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days until my birthday?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many legs does a spider have?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What day is February 30?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'I love Fridays.'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is the date of the battle?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What is 2 + 2?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'How many days to walk to Rome?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Is a whale a fish?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'What year was Rome founded?'), none).
expect(aeterna_date_reply(now(date(2026,12,25),1265), 'Tell me about the time you fell.'), none).
