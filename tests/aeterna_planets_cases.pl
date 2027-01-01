% aeterna_planets.pl: the solar system, as the planetary science pack has it.
expect(aeterna_planets_reply('What is Jupiter?'), some('Jupiter is a gas giant, a planet that orbits the Sun. It is the largest planet. Its major moons are Io, Europa, Ganymede, Callisto and Amalthea. The largest is Ganymede.')).
expect(aeterna_planets_reply('What is Mars?'), some('Mars is a rocky planet that orbits the Sun. It has two moons: Phobos and Deimos. The largest is Phobos.')).
expect(aeterna_planets_reply('What is the Earth?'), some('Earth is a rocky planet that orbits the Sun. It has one moon, the Moon.')).
expect(aeterna_planets_reply('What is Mercury?'), some('Mercury is a rocky planet that orbits the Sun. It is the smallest planet. It has no moons.')).
expect(aeterna_planets_reply('Tell me about Pluto.'), some('Pluto is a dwarf planet that orbits the Sun, in the Kuiper belt. It is the largest dwarf planet. It has five moons: Charon, Styx, Nix, Kerberos and Hydra. The largest is Charon.')).
expect(aeterna_planets_reply('What is Titan?'), some('Titan is a moon of Saturn, and the largest of its moons.')).
expect(aeterna_planets_reply('What is Europa?'), some('Europa is a moon of Jupiter.')).
% The kinds, in full.
expect(aeterna_planets_reply('What planets are there?'), some('There are eight planets: Mercury, Venus, Earth, Mars, Jupiter, Saturn, Uranus and Neptune.')).
expect(aeterna_planets_reply('How many planets are in the solar system?'), some('There are eight planets: Mercury, Venus, Earth, Mars, Jupiter, Saturn, Uranus and Neptune.')).
expect(aeterna_planets_reply('Name the dwarf planets.'), some('There are five dwarf planets: Ceres, Pluto, Haumea, Makemake and Eris.')).
% Yes, and a No earned by the pack's kinds.
expect(aeterna_planets_reply('Is Mars a planet?'), some('Yes, Mars is a planet.')).
expect(aeterna_planets_reply('Is Pluto a planet?'), some('No, Pluto is a dwarf planet, not a planet.')).
expect(aeterna_planets_reply('Is the moon a planet?'), some('No, the Moon is a moon of Earth.')).
expect(aeterna_planets_reply('Is the sun a planet?'), some('No. The Sun is not one of the eight planets: they orbit it.')).
expect(aeterna_planets_reply('Is Pluto a moon?'), some('No, Pluto is a dwarf planet.')).
expect(aeterna_planets_reply('Is Titan a moon of Saturn?'), some('Yes, Titan is a moon of Saturn.')).
expect(aeterna_planets_reply('Is Titan a moon of Jupiter?'), some('No, Titan is a moon of Saturn.')).
expect(aeterna_planets_reply('Is Uranus a gas giant?'), some('No, Uranus is an ice giant.')).
expect(aeterna_planets_reply('Does the moon orbit the Earth?'), some('Yes, the Moon orbits Earth.')).
% Moons under their planet; a count only where the pack states one.
expect(aeterna_planets_reply('Does Mars have moons?'), some('Yes. Mars has two moons: Phobos and Deimos. The largest is Phobos.')).
expect(aeterna_planets_reply('Does Venus have any moons?'), some('No. Venus has no moons.')).
expect(aeterna_planets_reply('How many moons does Jupiter have?'), some('I don\'t know how many moons Jupiter has in all. Its major moons are Io, Europa, Ganymede, Callisto and Amalthea.')).
expect(aeterna_planets_reply('What are Saturn\'s moons?'), some('Saturn\'s major moons are Mimas, Enceladus, Tethys, Dione, Rhea, Titan, Hyperion, Iapetus and Phoebe. The largest is Titan.')).
expect(aeterna_planets_reply('What is the largest moon of Jupiter?'), some('Ganymede is Jupiter\'s largest moon.')).
expect(aeterna_planets_reply('Does Makemake have moons?'), some('Yes. Makemake has one moon.')).
expect(aeterna_planets_reply('What does Titan orbit?'), some('Titan orbits Saturn.')).
expect(aeterna_planets_reply('Whose moon is Triton?'), some('Triton is a moon of Neptune.')).
expect(aeterna_planets_reply('Where is Pluto?'), some('Pluto orbits the Sun, in the Kuiper belt.')).
expect(aeterna_planets_reply('What kind of planet is Titan?'), some('Titan is not a planet; it is a moon of Saturn.')).
% Measurements: a superlative only of a kind listed in full, with every
% figure worked out from the pack's whole numbers.
expect(aeterna_planets_reply('What is the largest planet?'), some('The largest planet is Jupiter, a gas giant. It is about 139,822 km across, about 11 times as wide as Earth. It is also the most massive, about 318 times as massive as Earth, more than twice as massive as all the other planets together. Saturn is next, at about 116,464 km across.')).
expect(aeterna_planets_reply('What\'s the biggest planet in our solar system?'), some('The largest planet is Jupiter, a gas giant. It is about 139,822 km across, about 11 times as wide as Earth. It is also the most massive, about 318 times as massive as Earth, more than twice as massive as all the other planets together. Saturn is next, at about 116,464 km across.')).
expect(aeterna_planets_reply('Which planet is the smallest?'), some('The smallest planet is Mercury, a rocky planet. It is about 4,880 km across, about 38% as wide as Earth. Mars is next, at about 6,780 km across. Two moons are larger than Mercury: Ganymede and Titan.')).
expect(aeterna_planets_reply('Which planet is closest to the Sun?'), some('The planet closest to the Sun is Mercury, a rocky planet. It is about 57.9 million km from the Sun on average, about 39% as far as Earth. It goes around the Sun once in about 88 days. Venus is next, at about 108.2 million km.')).
expect(aeterna_planets_reply('Which planet is farthest from the sun?'), some('The planet farthest from the Sun is Neptune, an ice giant. It is about 4.5 billion km from the Sun on average, about 30 times as far as Earth. It goes around the Sun once in about 165 years. Uranus is next, at about 2.9 billion km. The dwarf planets Pluto, Haumea, Makemake and Eris orbit farther out.')).
expect(aeterna_planets_reply('What is the least massive planet?'), some('The least massive planet is Mercury, a rocky planet. It is about 5.5% as massive as Earth. Mars is next, at about 11% of Earth\'s mass.')).
expect(aeterna_planets_reply('What is the largest dwarf planet?'), some('The largest dwarf planet is Pluto, in the Kuiper belt. It is about 2,376 km across, about 19% as wide as Earth. Eris is next, at about 2,326 km across, but it is more massive.')).
expect(aeterna_planets_reply('What is the most massive dwarf planet?'), some('Of the dwarf planets whose mass I know, the most massive is Eris, in the scattered disc. It is about 0.3% as massive as Earth. Pluto is next, at about 0.2% of Earth\'s mass, but it is larger. I don\'t know the mass of Makemake.')).
expect(aeterna_planets_reply('What is the largest moon in the solar system?'), some('The largest moon in the solar system is Ganymede, a moon of Jupiter. It is about 5,268 km across, about 41% as wide as Earth. It is larger than the planet Mercury. Titan, a moon of Saturn, is next, at about 5,150 km across.')).
expect(aeterna_planets_reply('What is the smallest moon?'), some('I can\'t say which moon is the smallest: I know only the major moons, and the giant planets have many small ones.')).
expect(aeterna_planets_reply('Is Jupiter the largest planet?'), some('Yes, Jupiter is the largest planet. It is about 139,822 km across, about 11 times as wide as Earth.')).
expect(aeterna_planets_reply('Is Saturn the largest planet?'), some('No, Jupiter is the largest planet. Saturn is the second largest planet.')).
expect(aeterna_planets_reply('Is Pluto the smallest planet?'), some('No, Pluto is a dwarf planet, not a planet. The smallest planet is Mercury.')).
expect(aeterna_planets_reply('Is Neptune the closest planet to the Sun?'), some('No, Mercury is the planet closest to the Sun. Neptune is the eighth planet from the Sun.')).
expect(aeterna_planets_reply('How big is Mars?'), some('Mars is about 6,780 km across, about 53% as wide as Earth.')).
expect(aeterna_planets_reply('How big is Earth?'), some('Earth is about 12,742 km across.')).
expect(aeterna_planets_reply('How heavy is Jupiter?'), some('Jupiter is about 318 times as massive as Earth. It is the most massive planet.')).
expect(aeterna_planets_reply('How far away is Pluto?'), some('Pluto is about 5.9 billion km from the Sun on average, about 39 times as far as Earth. It goes around the Sun once in about 248 years.')).
expect(aeterna_planets_reply('How long is a year on Mars?'), some('A year on Mars is about 687 days, about 1.9 Earth years: it goes around the Sun once in that time.')).
expect(aeterna_planets_reply('How long is Neptune\'s year?'), some('A year on Neptune is about 165 Earth years: it goes around the Sun once in that time.')).
expect(aeterna_planets_reply('How big is Ganymede?'), some('Ganymede is about 5,268 km across, about 41% as wide as Earth. It is the largest moon in the solar system.')).
% Not known: a moon's mass, the distance of the Sun, the mass of Makemake.
expect(aeterna_planets_reply('How heavy is Titan?'), none).
expect(aeterna_planets_reply('How big is a planet?'), none).
expect(aeterna_planets_reply('What is the largest animal?'), none).
% Not its to answer: an article makes the word a common noun; what the
% pack does not hold; the dictionary's words.
expect(aeterna_planets_reply('What is a rhea?'), none).
expect(aeterna_planets_reply('What planets have rings?'), none).
expect(aeterna_planets_reply('What is a planet?'), none).
expect(aeterna_planets_reply('What is the moon?'), none).
expect(aeterna_planets_reply('How far is the sun?'), none).
expect(aeterna_planets_reply('My dog is called Pluto.'), none).
