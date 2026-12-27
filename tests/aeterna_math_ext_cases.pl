% aeterna_math_ext.pl: percentages and square roots. The long lists were worked
% out apart from it, by Python's fractions and 60-digit decimals.
expect(aeterna_math_more('What is 17% of 340?'), some('17% of 340 is 57.8.')).
expect(aeterna_math_more('What is 17 percent of 340?'), some('17% of 340 is 57.8.')).
expect(aeterna_math_more('17 per cent of 340'), some('17% of 340 is 57.8.')).
expect(aeterna_math_more('What is twenty percent of fifty?'), some('20% of 50 is 10.')).
expect(aeterna_math_more('What is 5% of 1,500?'), some('5% of 1500 is 75.')).
expect(aeterna_math_more('What is 10% of 20% of 300?'), some('10% of 20% of 300 is 6.')).
expect(aeterna_math_more('What is 12.5% of 80?'), some('12.5% of 80 is 10.')).
expect(aeterna_math_more('What is 10% of (50 + 3)?'), some('10% of (50 + 3) is 5.3.')).
expect(aeterna_math_more('What is 150% of 40?'), some('150% of 40 is 60.')).
expect(aeterna_math_more('Calculate 33.333333% of 1.'), some('33.333333% of 1 is about 0.333333.')).
expect(aeterna_math_more('What is 20% off 50?'), some('50 less 20% is 40.')).
expect(aeterna_math_more('Take 20% off 50.'), some('50 less 20% is 40.')).
expect(aeterna_math_more('Add 5% to 200.'), some('200 plus 5% is 210.')).
expect(aeterna_math_more('What is 200 + 10%?'), some('200 plus 10% is 220.')).
expect(aeterna_math_more('Increase 80 by 25%.'), some('80 plus 25% is 100.')).
expect(aeterna_math_more('What is 80 reduced by 25 percent?'), some('80 less 25% is 60.')).
expect(aeterna_math_more('What is 10% more than 90?'), some('90 plus 10% is 99.')).
expect(aeterna_math_more('What percentage of 80 is 20?'), some('20 is 25% of 80.')).
expect(aeterna_math_more('What percent is 20 of 80?'), some('20 is 25% of 80.')).
expect(aeterna_math_more('20 is what percent of 80?'), some('20 is 25% of 80.')).
expect(aeterna_math_more('What is 1 as a percentage of 3?'), some('1 is about 33.333333% of 3.')).
expect(aeterna_math_more('What percentage of 0 is 5?'), some('No percentage of 0 can be worked out: nothing can be divided by zero.')).
expect(aeterna_math_more('30 is 20% of what?'), some('30 is 20% of 150.')).
expect(aeterna_math_more('10 is 30% of what number?'), some('10 is 30% of about 33.333333.')).
expect(aeterna_math_more('What is the percentage change from 50 to 75?'), some('From 50 to 75 is an increase of 50%.')).
expect(aeterna_math_more('What is the percent decrease from 80 to 60?'), some('From 80 to 60 is a decrease of 25%.')).
expect(aeterna_math_more('What is the percentage change from 3 to 4?'), some('From 3 to 4 is an increase of about 33.333333%.')).
expect(aeterna_math_more('What is the percentage change from 0 to 4?'), some('A percentage change from 0 can\'t be worked out: nothing can be divided by zero.')).
expect(aeterna_math_more('What is the percentage change from 7 to 7?'), some('From 7 to 7 is no change.')).
expect(aeterna_math_more('What\'s the square root of 144?'), some('The square root of 144 is 12.')).
expect(aeterna_math_more('sqrt(16)'), some('The square root of (16) is 4.')).
expect(aeterna_math_more('√81'), some('The square root of 81 is 9.')).
expect(aeterna_math_more('What is the square root of twenty five?'), some('The square root of 25 is 5.')).
expect(aeterna_math_more('Square root of (9 + 16)'), some('The square root of (9 + 16) is 5.')).
expect(aeterna_math_more('What is the square root of -4?'), some('-4 has no real square root: no real number times itself is less than zero.')).
expect(aeterna_math_more('What is the square root of 1000000000000000?'), some('That is too large for me to work out exactly.')).
expect(aeterna_math_more('What is 50% of 9000000000000000000?'), some('That is too large for me to work out exactly.')).
% Not answered: no amount, or two meanings.
expect(aeterna_math_more('What is 2 + 2?'), none).
expect(aeterna_math_more('I\'m 100% sure.'), none).
expect(aeterna_math_more('What is 10% of 50 + 3?'), none).
expect(aeterna_math_more('What is the square root of 16 + 9?'), none).
expect(aeterna_math_more('What is 10% of my salary?'), none).
expect(aeterna_math_more('What is a percentage?'), none).
expect(aeterna_math_more('What is the square root of a tree?'), none).
expect(aeterna_math_more('What is the root of the problem?'), none).
expect(aeterna_math_more('What is 20% off?'), none).
expect(aeterna_math_more('Is 10% of 50 equal to 5?'), none).
expect(aeterna_math_more('What is a whale?'), none).
expect(aeterna_math_more('My phone is at 20%.'), none).
expect(aeterna_math_more('What percentage of people like jazz?'), none).
expect(aeterna_math_more('What is 10% of 1/0?'), none).
expect(aeterna_math_more('50% of the time it rains.'), none).
% Square roots, rounded to six decimals.
expect(aeterna_math_more('What is the square root of 2?'), some('The square root of 2 is about 1.414214.')).
expect(aeterna_math_more('What is the square root of 3?'), some('The square root of 3 is about 1.732051.')).
expect(aeterna_math_more('What is the square root of 0?'), some('The square root of 0 is 0.')).
expect(aeterna_math_more('What is the square root of 1?'), some('The square root of 1 is 1.')).
expect(aeterna_math_more('What is the square root of 0.25?'), some('The square root of 0.25 is 0.5.')).
expect(aeterna_math_more('What is the square root of 0.5?'), some('The square root of 0.5 is about 0.707107.')).
expect(aeterna_math_more('What is the square root of 2.25?'), some('The square root of 2.25 is 1.5.')).
expect(aeterna_math_more('What is the square root of 10?'), some('The square root of 10 is about 3.162278.')).
expect(aeterna_math_more('What is the square root of 99?'), some('The square root of 99 is about 9.949874.')).
expect(aeterna_math_more('What is the square root of 999999999999999?'), some('The square root of 999999999999999 is about 31622776.601684.')).
expect(aeterna_math_more('What is the square root of 999999999999?'), some('The square root of 999999999999 is about 999999.999999.')).
expect(aeterna_math_more('What is the square root of 0.000001?'), some('The square root of 0.000001 is 0.001.')).
expect(aeterna_math_more('What is the square root of 0.0000005?'), some('The square root of 0.0000005 is about 0.000707.')).
expect(aeterna_math_more('What is the square root of 123456.789?'), some('The square root of 123456.789 is about 351.364183.')).
expect(aeterna_math_more('What is the square root of 1.0000001?'), some('The square root of 1.0000001 is about 1.')).
expect(aeterna_math_more('What is the square root of 993908?'), some('The square root of 993908 is about 996.949347.')).
expect(aeterna_math_more('What is the square root of 404?'), some('The square root of 404 is about 20.099751.')).
expect(aeterna_math_more('What is the square root of 8797323216?'), some('The square root of 8797323216 is about 93794.046805.')).
expect(aeterna_math_more('What is the square root of 13247980736555?'), some('The square root of 13247980736555 is about 3639777.566906.')).
expect(aeterna_math_more('What is the square root of 611097?'), some('The square root of 611097 is about 781.726934.')).
expect(aeterna_math_more('What is the square root of 8?'), some('The square root of 8 is about 2.828427.')).
expect(aeterna_math_more('What is the square root of 614?'), some('The square root of 614 is about 24.779023.')).
expect(aeterna_math_more('What is the square root of 55?'), some('The square root of 55 is about 7.416198.')).
expect(aeterna_math_more('What is the square root of 1171979?'), some('The square root of 1171979 is about 1082.579789.')).
expect(aeterna_math_more('What is the square root of 1486?'), some('The square root of 1486 is about 38.548671.')).
expect(aeterna_math_more('What is the square root of 455824009?'), some('The square root of 455824009 is about 21350.03534.')).
expect(aeterna_math_more('What is the square root of 9?'), some('The square root of 9 is 3.')).
expect(aeterna_math_more('What is the square root of 28?'), some('The square root of 28 is about 5.291503.')).
expect(aeterna_math_more('What is the square root of 80004216501?'), some('The square root of 80004216501 is about 282850.166168.')).
expect(aeterna_math_more('What is the square root of 1703729684?'), some('The square root of 1703729684 is about 41276.260538.')).
expect(aeterna_math_more('What is the square root of 763?'), some('The square root of 763 is about 27.622455.')).
expect(aeterna_math_more('What is the square root of 921773490?'), some('The square root of 921773490 is about 30360.722817.')).
expect(aeterna_math_more('What is the square root of 296?'), some('The square root of 296 is about 17.204651.')).
expect(aeterna_math_more('What is the square root of 2420198?'), some('The square root of 2420198 is about 1555.698557.')).
expect(aeterna_math_more('What is the square root of 126478448?'), some('The square root of 126478448 is about 11246.263735.')).
expect(aeterna_math_more('What is the square root of 9914853944?'), some('The square root of 9914853944 is about 99573.35961.')).
expect(aeterna_math_more('What is the square root of 25437725506196?'), some('The square root of 25437725506196 is about 5043582.606263.')).
expect(aeterna_math_more('What is the square root of 74?'), some('The square root of 74 is about 8.602325.')).
expect(aeterna_math_more('What is the square root of 2744112455?'), some('The square root of 2744112455 is about 52384.276792.')).
expect(aeterna_math_more('What is the square root of 102163?'), some('The square root of 102163 is about 319.629473.')).
expect(aeterna_math_more('What is the square root of 764623112?'), some('The square root of 764623112 is about 27651.819325.')).
expect(aeterna_math_more('What is the square root of 72?'), some('The square root of 72 is about 8.485281.')).
expect(aeterna_math_more('What is the square root of 8133?'), some('The square root of 8133 is about 90.183147.')).
expect(aeterna_math_more('What is the square root of 58118295906?'), some('The square root of 58118295906 is about 241077.364981.')).
expect(aeterna_math_more('What is the square root of 8191851885295?'), some('The square root of 8191851885295 is about 2862141.136509.')).
expect(aeterna_math_more('What is the square root of 8261117831?'), some('The square root of 8261117831 is about 90890.691663.')).
expect(aeterna_math_more('What is the square root of 314328?'), some('The square root of 314328 is about 560.649623.')).
expect(aeterna_math_more('What is the square root of 2945?'), some('The square root of 2945 is about 54.267854.')).
expect(aeterna_math_more('What is the square root of 269637315104?'), some('The square root of 269637315104 is about 519266.131289.')).
expect(aeterna_math_more('What is the square root of 73?'), some('The square root of 73 is about 8.544004.')).
expect(aeterna_math_more('What is the square root of 68838?'), some('The square root of 68838 is about 262.369968.')).
expect(aeterna_math_more('What is the square root of 46100526?'), some('The square root of 46100526 is about 6789.736814.')).
expect(aeterna_math_more('What is the square root of 315460340794?'), some('The square root of 315460340794 is about 561658.562468.')).
expect(aeterna_math_more('What is the square root of 4209818936?'), some('The square root of 4209818936 is about 64883.117496.')).
expect(aeterna_math_more('What is the square root of 65?'), some('The square root of 65 is about 8.062258.')).
expect(aeterna_math_more('What is the square root of 2767604?'), some('The square root of 2767604 is about 1663.611734.')).
expect(aeterna_math_more('What is the square root of 2672938776622?'), some('The square root of 2672938776622 is about 1634912.467572.')).
expect(aeterna_math_more('What is the square root of 56599395?'), some('The square root of 56599395 is about 7523.256941.')).
expect(aeterna_math_more('What is the square root of 5522547776202?'), some('The square root of 5522547776202 is about 2350010.165127.')).
expect(aeterna_math_more('What is the square root of 729070?'), some('The square root of 729070 is about 853.85596.')).
expect(aeterna_math_more('What is the square root of 623241?'), some('The square root of 623241 is about 789.456142.')).
expect(aeterna_math_more('What is the square root of 77832216?'), some('The square root of 77832216 is about 8822.256854.')).
expect(aeterna_math_more('What is the square root of 1208845197162?'), some('The square root of 1208845197162 is about 1099474.964318.')).
expect(aeterna_math_more('What is the square root of 66723476323713?'), some('The square root of 66723476323713 is about 8168443.935274.')).
expect(aeterna_math_more('What is the square root of 71571988762?'), some('The square root of 71571988762 is about 267529.416629.')).
expect(aeterna_math_more('What is the square root of 4?'), some('The square root of 4 is 2.')).
expect(aeterna_math_more('What is the square root of 40568718192?'), some('The square root of 40568718192 is about 201416.777335.')).
expect(aeterna_math_more('What is the square root of 976614537807?'), some('The square root of 976614537807 is about 988238.097731.')).
expect(aeterna_math_more('What is the square root of 1490376253?'), some('The square root of 1490376253 is about 38605.391502.')).
expect(aeterna_math_more('What is the square root of 47709585?'), some('The square root of 47709585 is about 6907.212535.')).
expect(aeterna_math_more('What is the square root of 625?'), some('The square root of 625 is 25.')).
expect(aeterna_math_more('What is the square root of 63?'), some('The square root of 63 is about 7.937254.')).
expect(aeterna_math_more('What is the square root of 3.787?'), some('The square root of 3.787 is about 1.946022.')).
expect(aeterna_math_more('What is the square root of 132.757?'), some('The square root of 132.757 is about 11.522022.')).
expect(aeterna_math_more('What is the square root of 50.401?'), some('The square root of 50.401 is about 7.099366.')).
expect(aeterna_math_more('What is the square root of 8330000.83?'), some('The square root of 8330000.83 is about 2886.174082.')).
expect(aeterna_math_more('What is the square root of 57.412?'), some('The square root of 57.412 is about 7.577071.')).
expect(aeterna_math_more('What is the square root of 36416.905?'), some('The square root of 36416.905 is about 190.832138.')).
expect(aeterna_math_more('What is the square root of 55.885?'), some('The square root of 55.885 is about 7.475627.')).
expect(aeterna_math_more('What is the square root of 36493.724?'), some('The square root of 36493.724 is about 191.033306.')).
expect(aeterna_math_more('What is the square root of 5878.700?'), some('The square root of 5878.700 is about 76.672681.')).
expect(aeterna_math_more('What is the square root of 3780.155?'), some('The square root of 3780.155 is about 61.482965.')).
expect(aeterna_math_more('What is the square root of 2.155?'), some('The square root of 2.155 is about 1.467992.')).
expect(aeterna_math_more('What is the square root of 84.239?'), some('The square root of 84.239 is about 9.178181.')).
expect(aeterna_math_more('What is the square root of 7.852?'), some('The square root of 7.852 is about 2.802142.')).
expect(aeterna_math_more('What is the square root of 23900.270?'), some('The square root of 23900.270 is about 154.597122.')).
expect(aeterna_math_more('What is the square root of 4.150?'), some('The square root of 4.150 is about 2.037155.')).
expect(aeterna_math_more('What is the square root of 8758.379?'), some('The square root of 8758.379 is about 93.586212.')).
expect(aeterna_math_more('What is the square root of 74231.327?'), some('The square root of 74231.327 is about 272.454266.')).
expect(aeterna_math_more('What is the square root of 88.880?'), some('The square root of 88.880 is about 9.427619.')).
expect(aeterna_math_more('What is the square root of 80949.671?'), some('The square root of 80949.671 is about 284.516557.')).
expect(aeterna_math_more('What is the square root of 775720.56?'), some('The square root of 775720.56 is about 880.749999.')).
expect(aeterna_math_more('What is the square root of 9163.402?'), some('The square root of 9163.402 is about 95.72566.')).
expect(aeterna_math_more('What is the square root of 6536.404?'), some('The square root of 6536.404 is about 80.84803.')).
expect(aeterna_math_more('What is the square root of 7.650?'), some('The square root of 7.650 is about 2.765863.')).
expect(aeterna_math_more('What is the square root of 1019.196?'), some('The square root of 1019.196 is about 31.924849.')).
expect(aeterna_math_more('What is the square root of 3.452?'), some('The square root of 3.452 is about 1.857956.')).
expect(aeterna_math_more('What is the square root of 14.349?'), some('The square root of 14.349 is about 3.788007.')).
expect(aeterna_math_more('What is the square root of 6891.105?'), some('The square root of 6891.105 is about 83.01268.')).
expect(aeterna_math_more('What is the square root of 9.155?'), some('The square root of 9.155 is about 3.025723.')).
expect(aeterna_math_more('What is the square root of 13299.972?'), some('The square root of 13299.972 is about 115.325505.')).
expect(aeterna_math_more('What is the square root of 628.27?'), some('The square root of 628.27 is about 25.065315.')).
expect(aeterna_math_more('What is the square root of 3.629?'), some('The square root of 3.629 is about 1.904993.')).
expect(aeterna_math_more('What is the square root of 2433.650?'), some('The square root of 2433.650 is about 49.332038.')).
expect(aeterna_math_more('What is the square root of 978.356?'), some('The square root of 978.356 is about 31.278683.')).
expect(aeterna_math_more('What is the square root of 47731.486?'), some('The square root of 47731.486 is about 218.475367.')).
expect(aeterna_math_more('What is the square root of 1.870?'), some('The square root of 1.870 is about 1.367479.')).
expect(aeterna_math_more('What is the square root of 7634.492?'), some('The square root of 7634.492 is about 87.37558.')).
expect(aeterna_math_more('What is the square root of 5109.88?'), some('The square root of 5109.88 is about 71.483425.')).
expect(aeterna_math_more('What is the square root of 13.768?'), some('The square root of 13.768 is about 3.710526.')).
expect(aeterna_math_more('What is the square root of 758.272?'), some('The square root of 758.272 is about 27.536739.')).
expect(aeterna_math_more('What is the square root of 2645.529?'), some('The square root of 2645.529 is about 51.434706.')).
% Percentages.
expect(aeterna_math_more('What is 26.68% of 153724?'), some('26.68% of 153724 is 41013.5632.')).
expect(aeterna_math_more('What percentage of 1082 is 1553?'), some('1553 is about 143.530499% of 1082.')).
expect(aeterna_math_more('What is 82.12% of 375.22?'), some('82.12% of 375.22 is 308.130664.')).
expect(aeterna_math_more('What percentage of 457 is 1581?'), some('1581 is about 345.95186% of 457.')).
expect(aeterna_math_more('What is 69.65% of 667358?'), some('69.65% of 667358 is 464814.847.')).
expect(aeterna_math_more('What percentage of 491 is 1651?'), some('1651 is about 336.252546% of 491.')).
expect(aeterna_math_more('What is 210% of 530.64?'), some('210% of 530.64 is 1114.344.')).
expect(aeterna_math_more('What percentage of 60 is 1498?'), some('1498 is about 2496.666667% of 60.')).
expect(aeterna_math_more('What is 35.61% of 709.78?'), some('35.61% of 709.78 is 252.752658.')).
expect(aeterna_math_more('What percentage of 1656 is 916?'), some('916 is about 55.31401% of 1656.')).
expect(aeterna_math_more('What is 92.45% of 84451?'), some('92.45% of 84451 is 78074.9495.')).
expect(aeterna_math_more('What percentage of 403 is 963?'), some('963 is about 238.957816% of 403.')).
expect(aeterna_math_more('What is 87% of 931.84?'), some('87% of 931.84 is 810.7008.')).
expect(aeterna_math_more('What percentage of 1318 is 1638?'), some('1638 is about 124.279211% of 1318.')).
expect(aeterna_math_more('What is 84.16% of 820305?'), some('84.16% of 820305 is 690368.688.')).
expect(aeterna_math_more('What percentage of 1821 is 980?'), some('980 is about 53.816584% of 1821.')).
expect(aeterna_math_more('What is 55.82% of 820.93?'), some('55.82% of 820.93 is 458.243126.')).
expect(aeterna_math_more('What percentage of 823 is 949?'), some('949 is about 115.309842% of 823.')).
expect(aeterna_math_more('What is 191% of 178262?'), some('191% of 178262 is 340480.42.')).
expect(aeterna_math_more('What percentage of 1854 is 1210?'), some('1210 is about 65.264293% of 1854.')).
expect(aeterna_math_more('What is 83.19% of 689196?'), some('83.19% of 689196 is 573342.1524.')).
expect(aeterna_math_more('What percentage of 1123 is 1124?'), some('1124 is about 100.089047% of 1123.')).
expect(aeterna_math_more('What is 34% of 767.18?'), some('34% of 767.18 is 260.8412.')).
expect(aeterna_math_more('What percentage of 399 is 1786?'), some('1786 is about 447.619048% of 399.')).
expect(aeterna_math_more('What is 27.4% of 223116?'), some('27.4% of 223116 is 61133.784.')).
expect(aeterna_math_more('What percentage of 1202 is 1565?'), some('1565 is about 130.199667% of 1202.')).
expect(aeterna_math_more('What is 33.70% of 134.8?'), some('33.70% of 134.8 is 45.4276.')).
expect(aeterna_math_more('What percentage of 939 is 1839?'), some('1839 is about 195.846645% of 939.')).
expect(aeterna_math_more('What is 74.67% of 867319?'), some('74.67% of 867319 is 647627.0973.')).
expect(aeterna_math_more('What percentage of 311 is 1090?'), some('1090 is about 350.482315% of 311.')).
expect(aeterna_math_more('What is 65.3% of 814226?'), some('65.3% of 814226 is 531689.578.')).
expect(aeterna_math_more('What percentage of 1637 is 1590?'), some('1590 is about 97.128894% of 1637.')).
expect(aeterna_math_more('What is 22.19% of 649175?'), some('22.19% of 649175 is 144051.9325.')).
expect(aeterna_math_more('What percentage of 1398 is 668?'), some('668 is about 47.782546% of 1398.')).
expect(aeterna_math_more('What is 67.72% of 822370?'), some('67.72% of 822370 is 556908.964.')).
expect(aeterna_math_more('What percentage of 392 is 509?'), some('509 is about 129.846939% of 392.')).
expect(aeterna_math_more('What is 5.13% of 589016?'), some('5.13% of 589016 is 30216.5208.')).
expect(aeterna_math_more('What percentage of 667 is 908?'), some('908 is about 136.131934% of 667.')).
expect(aeterna_math_more('What is 157% of 283.58?'), some('157% of 283.58 is 445.2206.')).
expect(aeterna_math_more('What percentage of 1929 is 1040?'), some('1040 is about 53.913945% of 1929.')).
expect(aeterna_math_more('What is 89.67% of 572.26?'), some('89.67% of 572.26 is 513.145542.')).
expect(aeterna_math_more('What percentage of 854 is 281?'), some('281 is about 32.903981% of 854.')).
expect(aeterna_math_more('What is 50.57% of 687.31?'), some('50.57% of 687.31 is 347.572667.')).
expect(aeterna_math_more('What percentage of 436 is 150?'), some('150 is about 34.40367% of 436.')).
expect(aeterna_math_more('What is 172% of 733.83?'), some('172% of 733.83 is 1262.1876.')).
expect(aeterna_math_more('What percentage of 519 is 293?'), some('293 is about 56.454721% of 519.')).
expect(aeterna_math_more('What is 227% of 975.13?'), some('227% of 975.13 is 2213.5451.')).
expect(aeterna_math_more('What percentage of 998 is 1813?'), some('1813 is about 181.663327% of 998.')).
expect(aeterna_math_more('What is 42% of 441.66?'), some('42% of 441.66 is 185.4972.')).
expect(aeterna_math_more('What percentage of 863 is 695?'), some('695 is about 80.533024% of 863.')).
expect(aeterna_math_more('What is 51% of 374.3?'), some('51% of 374.3 is 190.893.')).
expect(aeterna_math_more('What percentage of 940 is 1135?'), some('1135 is about 120.744681% of 940.')).
expect(aeterna_math_more('What is 90.3% of 529.80?'), some('90.3% of 529.80 is 478.4094.')).
expect(aeterna_math_more('What percentage of 1968 is 1050?'), some('1050 is about 53.353659% of 1968.')).
expect(aeterna_math_more('What is 17% of 88145?'), some('17% of 88145 is 14984.65.')).
expect(aeterna_math_more('What percentage of 1596 is 1856?'), some('1856 is about 116.290727% of 1596.')).
expect(aeterna_math_more('What is 47% of 432.87?'), some('47% of 432.87 is 203.4489.')).
expect(aeterna_math_more('What percentage of 306 is 832?'), some('832 is about 271.895425% of 306.')).
expect(aeterna_math_more('What is 65.74% of 334.12?'), some('65.74% of 334.12 is 219.650488.')).
expect(aeterna_math_more('What percentage of 1638 is 118?'), some('118 is about 7.203907% of 1638.')).
expect(aeterna_math_more('What is 177% of 281987?'), some('177% of 281987 is 499116.99.')).
expect(aeterna_math_more('What percentage of 534 is 1642?'), some('1642 is about 307.490637% of 534.')).
expect(aeterna_math_more('What is 22% of 883.16?'), some('22% of 883.16 is 194.2952.')).
expect(aeterna_math_more('What percentage of 695 is 24?'), some('24 is about 3.453237% of 695.')).
expect(aeterna_math_more('What is 142% of 45305?'), some('142% of 45305 is 64333.1.')).
expect(aeterna_math_more('What percentage of 225 is 1922?'), some('1922 is about 854.222222% of 225.')).
expect(aeterna_math_more('What is 249% of 206.40?'), some('249% of 206.40 is 513.936.')).
expect(aeterna_math_more('What percentage of 1556 is 1088?'), some('1088 is about 69.922879% of 1556.')).
expect(aeterna_math_more('What is 53% of 355.3?'), some('53% of 355.3 is 188.309.')).
expect(aeterna_math_more('What percentage of 32 is 76?'), some('76 is 237.5% of 32.')).
expect(aeterna_math_more('What is 5% of 486.32?'), some('5% of 486.32 is 24.316.')).
expect(aeterna_math_more('What percentage of 1349 is 218?'), some('218 is about 16.160119% of 1349.')).
expect(aeterna_math_more('What is 83.56% of 854.51?'), some('83.56% of 854.51 is 714.028556.')).
expect(aeterna_math_more('What percentage of 441 is 1409?'), some('1409 is about 319.501134% of 441.')).
expect(aeterna_math_more('What is 59% of 424357?'), some('59% of 424357 is 250370.63.')).
expect(aeterna_math_more('What percentage of 145 is 30?'), some('30 is about 20.689655% of 145.')).
expect(aeterna_math_more('What is 94.33% of 56.11?'), some('94.33% of 56.11 is 52.928563.')).
expect(aeterna_math_more('What percentage of 1037 is 1783?'), some('1783 is about 171.938284% of 1037.')).
expect(aeterna_math_more('What is 172% of 300.6?'), some('172% of 300.6 is 517.032.')).
expect(aeterna_math_more('What percentage of 323 is 380?'), some('380 is about 117.647059% of 323.')).
expect(aeterna_math_more('What is 57.1% of 984.43?'), some('57.1% of 984.43 is 562.10953.')).
expect(aeterna_math_more('What percentage of 71 is 501?'), some('501 is about 705.633803% of 71.')).
expect(aeterna_math_more('What is 39.28% of 1.43?'), some('39.28% of 1.43 is 0.561704.')).
expect(aeterna_math_more('What percentage of 973 is 172?'), some('172 is about 17.677287% of 973.')).
expect(aeterna_math_more('What is 72% of 260235?'), some('72% of 260235 is 187369.2.')).
expect(aeterna_math_more('What percentage of 1674 is 542?'), some('542 is about 32.377539% of 1674.')).
expect(aeterna_math_more('What is 23% of 23.39?'), some('23% of 23.39 is 5.3797.')).
expect(aeterna_math_more('What percentage of 477 is 1290?'), some('1290 is about 270.440252% of 477.')).
expect(aeterna_math_more('What is 22% of 914.92?'), some('22% of 914.92 is 201.2824.')).
expect(aeterna_math_more('What percentage of 668 is 1566?'), some('1566 is about 234.431138% of 668.')).
expect(aeterna_math_more('What is 63.20% of 759333?'), some('63.20% of 759333 is 479898.456.')).
expect(aeterna_math_more('What percentage of 1690 is 90?'), some('90 is about 5.325444% of 1690.')).
expect(aeterna_math_more('What is 91.66% of 769500?'), some('91.66% of 769500 is 705323.7.')).
expect(aeterna_math_more('What percentage of 1073 is 1864?'), some('1864 is about 173.718546% of 1073.')).
expect(aeterna_math_more('What is 193% of 866553?'), some('193% of 866553 is 1672447.29.')).
expect(aeterna_math_more('What percentage of 64 is 175?'), some('175 is 273.4375% of 64.')).
expect(aeterna_math_more('What is 17.82% of 110013?'), some('17.82% of 110013 is 19604.3166.')).
expect(aeterna_math_more('What percentage of 39 is 1286?'), some('1286 is about 3297.435897% of 39.')).
expect(aeterna_math_more('What is 161% of 270.1?'), some('161% of 270.1 is 434.861.')).
expect(aeterna_math_more('What percentage of 144 is 1634?'), some('1634 is about 1134.722222% of 144.')).
expect(aeterna_math_more('What is 192% of 538.9?'), some('192% of 538.9 is 1034.688.')).
expect(aeterna_math_more('What percentage of 1658 is 517?'), some('517 is about 31.182147% of 1658.')).
expect(aeterna_math_more('What is 20% of 757.84?'), some('20% of 757.84 is 151.568.')).
expect(aeterna_math_more('What percentage of 1732 is 1012?'), some('1012 is about 58.429561% of 1732.')).
expect(aeterna_math_more('What is 9.62% of 804227?'), some('9.62% of 804227 is 77366.6374.')).
expect(aeterna_math_more('What percentage of 1229 is 159?'), some('159 is about 12.937347% of 1229.')).
expect(aeterna_math_more('What is 42.33% of 651324?'), some('42.33% of 651324 is 275705.4492.')).
expect(aeterna_math_more('What percentage of 125 is 988?'), some('988 is 790.4% of 125.')).
expect(aeterna_math_more('What is 125% of 222.87?'), some('125% of 222.87 is 278.5875.')).
expect(aeterna_math_more('What percentage of 1452 is 596?'), some('596 is about 41.046832% of 1452.')).
expect(aeterna_math_more('What is 36.60% of 488993?'), some('36.60% of 488993 is 178971.438.')).
expect(aeterna_math_more('What percentage of 176 is 639?'), some('639 is about 363.068182% of 176.')).
expect(aeterna_math_more('What is 60.3% of 78.65?'), some('60.3% of 78.65 is 47.42595.')).
expect(aeterna_math_more('What percentage of 793 is 551?'), some('551 is about 69.482976% of 793.')).
expect(aeterna_math_more('What is 54% of 765.68?'), some('54% of 765.68 is 413.4672.')).
expect(aeterna_math_more('What percentage of 737 is 1952?'), some('1952 is about 264.857531% of 737.')).
expect(aeterna_math_more('What is 77.81% of 115.91?'), some('77.81% of 115.91 is 90.189571.')).
expect(aeterna_math_more('What percentage of 1020 is 474?'), some('474 is about 46.470588% of 1020.')).
expect(aeterna_math_more('What is 230% of 3.63?'), some('230% of 3.63 is 8.349.')).
expect(aeterna_math_more('What percentage of 619 is 831?'), some('831 is about 134.248788% of 619.')).
% The least 64-bit number, in a sum or alone, was an error and not an answer.
expect(aeterna_math_reply('0 -9223372036854775808'), none).
expect(aeterna_math_reply('9223372036854775807 -9223372036854775808'), none).
expect(aeterna_math_reply('What is 2 + 2?'), some('2 + 2 = 4')).
% Which replies were rounded, and so are not called exact.
expect(t_rounded('What is the square root of 2?'), some(yes)).
expect(t_rounded('What percentage of 1020 is 474?'), some(yes)).
expect(t_rounded('30 is 7% of what?'), some(yes)).
expect(t_rounded('What is 10 divided by 3?'), some(yes)).
expect(t_rounded('What is 1/3 + 1/3?'), some(yes)).
expect(t_rounded('What is 0.001 * 0.0001?'), some(yes)).
expect(t_rounded('What is the square root of 9?'), none).
expect(t_rounded('What is 17% of 340?'), none).
expect(t_rounded('What is 10 / 4?'), none).
expect(t_rounded('What is 1/3 + 1/3 + 1/3?'), none).
expect(t_rounded('Is 2 + 2 = 4?'), none).
expect(t_rounded('What is 1 / 0?'), none).
t_rounded(Q, yes) :- ( aeterna_math_reply(Q, R) -> true ; aeterna_math_more(Q, R) ), aeterna_math_rounded(R).
