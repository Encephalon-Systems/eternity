% aeterna_planets.pl: the solar system, as the planetary science pack has it.
expect(aeterna_planets_reply('What is Jupiter?'), some('Jupiter is a gas giant, a planet that orbits the Sun. Its major moons are Io, Europa, Ganymede, Callisto and Amalthea. The largest is Ganymede.')).
expect(aeterna_planets_reply('What is Mars?'), some('Mars is a rocky planet that orbits the Sun. It has two moons: Phobos and Deimos. The largest is Phobos.')).
expect(aeterna_planets_reply('What is the Earth?'), some('Earth is a rocky planet that orbits the Sun. It has one moon, the Moon.')).
expect(aeterna_planets_reply('What is Mercury?'), some('Mercury is a rocky planet that orbits the Sun. It has no moons.')).
expect(aeterna_planets_reply('Tell me about Pluto.'), some('Pluto is a dwarf planet that orbits the Sun, in the Kuiper belt. It has five moons: Charon, Styx, Nix, Kerberos and Hydra. The largest is Charon.')).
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
% Not its to answer: an article makes the word a common noun; what the
% pack does not hold; the dictionary's words.
expect(aeterna_planets_reply('What is a rhea?'), none).
expect(aeterna_planets_reply('What planets have rings?'), none).
expect(aeterna_planets_reply('What is a planet?'), none).
expect(aeterna_planets_reply('What is the moon?'), none).
expect(aeterna_planets_reply('How far is the sun?'), none).
expect(aeterna_planets_reply('My dog is called Pluto.'), none).
