% Hand-written cases for chronos_ext.pl's English (chrono has no opinion
% on these). Today is Wednesday 28 February 2024 unless a case says not.

expect(chronos_understand(date(2024,2,28), yesterday), some(date(2024,2,27))).
expect(chronos_understand(date(2024,2,28), 'Yesterday'), some(date(2024,2,27))).
expect(chronos_understand(date(2024,2,28), 'the day before yesterday'), some(date(2024,2,26))).
expect(chronos_understand(date(2024,2,28), tomorrow), some(date(2024,2,29))).
expect(chronos_understand(date(2024,2,28), 'Tomorrow'), some(date(2024,2,29))).
expect(chronos_understand(date(2024,2,28), 'last week'), some(date(2024,2,21))).
expect(chronos_understand(date(2024,2,28), 'last wednesday'), some(date(2024,2,21))).
expect(chronos_understand(date(2024,2,28), 'last thursday'), some(date(2024,2,22))).
expect(chronos_understand(date(2024,2,28), 'last tuesday'), some(date(2024,2,27))).
expect(chronos_understand(date(2024,2,28), 'this wednesday'), some(date(2024,2,28))).
expect(chronos_understand(date(2024,2,28), 'this friday'), some(date(2024,3,1))).
expect(chronos_understand(date(2024,2,28), 'Friday'), some(date(2024,3,1))).
expect(chronos_understand(date(2024,2,28), 'Next Wednesday'), some(date(2024,3,6))).
expect(chronos_understand(date(2024,2,28), 'on Monday'), some(date(2024,3,4))).
expect(chronos_understand(date(2024,2,28), '3 days ago'), some(date(2024,2,25))).
expect(chronos_understand(date(2024,2,28), 'a week ago'), some(date(2024,2,21))).
expect(chronos_understand(date(2024,2,28), 'two weeks from now'), some(date(2024,3,13))).
expect(chronos_understand(date(2024,2,28), 'in a fortnight'), some(date(2024,3,13))).
expect(chronos_understand(date(2024,2,28), 'in two months'), some(date(2024,4,28))).
expect(chronos_understand(date(2024,1,31), 'in a month'), some(date(2024,2,29))).
expect(chronos_understand(date(2024,1,31), 'next month'), some(date(2024,2,29))).
expect(chronos_understand(date(2024,3,31), 'last month'), some(date(2024,2,29))).
expect(chronos_understand(date(2024,2,29), 'last year'), some(date(2023,2,28))).
expect(chronos_understand(date(2024,2,29), 'next year'), some(date(2025,2,28))).
expect(chronos_understand(date(2024,11,30), 'in 3 months'), some(date(2025,2,28))).
expect(chronos_understand(date(2024,2,28), '2 years ago'), some(date(2022,2,28))).
expect(chronos_understand(date(2024,2,28), 'an hour ago'), none).
expect(chronos_understand(date(2024,2,28), 'in 1000000000 days'), none).
expect(chronos_understand(date(2024,2,28), someday), none).
expect(chronos_understand(date(2024,2,28), ''), none).
expect(chronos_understand(date(2024,2,28), ago), none).

expect(chronos_understand(date(2024,2,28), 'march 5'), some(date(2024,3,5))).
expect(chronos_understand(date(2024,2,28), 'March 5th'), some(date(2024,3,5))).
expect(chronos_understand(date(2024,2,28), '5 march'), some(date(2024,3,5))).
expect(chronos_understand(date(2024,2,28), 'the 5th of March'), some(date(2024,3,5))).
expect(chronos_understand(date(2024,2,28), 'on march 5'), some(date(2024,3,5))).
expect(chronos_understand(date(2024,2,28), 'march 5, 2025'), some(date(2025,3,5))).
expect(chronos_understand(date(2024,2,28), 'march 5 2025'), some(date(2025,3,5))).
expect(chronos_understand(date(2024,2,28), 'sept 9'), some(date(2024,9,9))).
expect(chronos_understand(date(2024,2,28), 'feb 28'), some(date(2024,2,28))).
expect(chronos_understand(date(2024,2,28), 'feb 27'), some(date(2025,2,27))).
expect(chronos_understand(date(2024,3,1), 'february 29'), some(date(2028,2,29))).
expect(chronos_understand(date(2024,2,28), 'february 30'), none).
expect(chronos_understand(date(2024,2,28), 'february 29, 2025'), none).
expect(chronos_understand(date(2024,2,28), 'march 1st'), some(date(2024,3,1))).
expect(chronos_understand(date(2024,2,28), 'march 2nd'), some(date(2024,3,2))).
expect(chronos_understand(date(2024,2,28), 'march 3rd'), some(date(2024,3,3))).
expect(chronos_understand(date(2024,2,28), 'march 11th'), some(date(2024,3,11))).
expect(chronos_understand(date(2024,2,28), 'march 22nd'), some(date(2024,3,22))).
expect(chronos_understand(date(2024,2,28), 'march 23rd'), some(date(2024,3,23))).
expect(chronos_understand(date(2024,2,28), 'march 11st'), none).
expect(chronos_understand(date(2024,2,28), 'march 5nd'), none).
expect(chronos_understand(date(2024,2,28), 'march 32'), none).
expect(chronos_understand(date(2024,2,28), 'may'), none).

expect(chronos_date_words(date(2024,3,1)), some('Friday, 1 March 2024')).
expect(chronos_date_words(date(1,1,1)), some('Monday, 1 January 1')).
expect(chronos_date_words(date(0,1,1)), some('Saturday, 1 January 1 BC')).

expect(chronos_relative_words(date(2024,2,28), date(2024,2,28)), some(today)).
expect(chronos_relative_words(date(2024,2,28), date(2024,2,29)), some(tomorrow)).
expect(chronos_relative_words(date(2024,2,28), date(2024,2,27)), some(yesterday)).
expect(chronos_relative_words(date(2024,2,28), date(2024,3,4)), some('in 5 days')).
expect(chronos_relative_words(date(2024,2,28), date(2024,2,20)), some('8 days ago')).

expect(chronos_clock('9am'), some(540)).
expect(chronos_clock('9 am'), some(540)).
expect(chronos_clock('9:30pm'), some(1290)).
expect(chronos_clock('12am'), some(0)).
expect(chronos_clock('12pm'), some(720)).
expect(chronos_clock('12:15 AM'), some(15)).
expect(chronos_clock(noon), some(720)).
expect(chronos_clock('Midnight'), some(0)).
expect(chronos_clock('21:15'), some(1275)).
expect(chronos_clock('13pm'), none).
expect(chronos_clock('0am'), none).
expect(chronos_clock('9:5pm'), none).
expect(chronos_clock('9:60am'), none).
expect(chronos_clock(pm), none).

expect(chronos_clock_range('9am to 10:30am'), some(range(540,630))).
expect(chronos_clock_range('from 9 am until noon'), some(range(540,720))).
expect(chronos_clock_range('10pm to midnight'), some(range(1320,1440))).
expect(chronos_clock_range('From 09:00 to 17:30'), some(range(540,1050))).
expect(chronos_clock_range('10pm to 1am'), none).
expect(chronos_clock_range('noon to noon'), none).
