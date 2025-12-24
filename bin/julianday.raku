#!/usr/bin/env raku
# JD routines -- just for comparison, as Raku already implements these for us
#
# The subroutine header references are 
# formula number and page number in Meeus 1998. 
# Everything in this file is from Chapter 7, Julian Day

=begin comment
Meeus makes the following distinction:
JD is the UT1 count in natural (variable-length) nycthemera
JDE is the TT (or TDB) count in fixed nycthemera of exactly 86400 s (SI) each

(So expressions in Julian centuries will correspond to JDE, not JD.)
JDE stands for "Julian day - Ephemeris", as in Ephemeris Time, which
is what we used to call TT. For the difference between UT1 and TT, 
∆T tables need consulting: currently ∆T ~ 69 s

In the algorithms as written out in the book 
* INT is interpreted as equivalent to .floor (however, the algorithms
  given do not apply INT to any negative numbers, so we can't actually make 
  any use of this stipulation).
* In the year argument, use 0 for 1 BCE, use -1 for 2 BCE, etc.

=end comment

#| 7.1  (p 61)  Not valid for years before -4712 (=4713 BCE)
#| we use 30.6 because the 30.6001 is not necessary in Raku
sub jd( Int  $year  is copy,
	Int  $month is copy,
	Real $daytod,		#= $day + tod($h, $m, $s)
--> Real ) {
	if $year < -4712 { die "JD algorithm invalid before 4713 BCE" }
	if $month < 3 {
		$year--;
		$month += 12;
	}
	my ($A, $B) = ($year/100).floor, 0;
	unless julian-calendar($year, $month, $daytod) {
		$B = 2 - $A + ($A/4).floor;
	}
 
	  (365.25 * ($year  + 4716)).floor
	+ ( 30.6  * ($month +    1)).floor
	+            $daytod
	+            $B
	-            1524.5
}

sub tod( Int $hour, Int $minute, Real $second --> Real ) { 
	((($second/60) + $minute)/60 + $hour)/24
}

#| According to the specification on p. 59 of the book, no dates are 
#| ever recorded as 1582-10-05 nor 1582-10-14, nor any of the days 
#| between the two. Ephemerides that cover the 16th c. CE are 
#| expected to normalize accordingly.
sub julian-calendar(Int $year, Int $month, Real $daytod --> Bool) {
	$year < 1582 or
	($year == 1582 and $month < 10) or
	($year == 1582 and $month == 10 and $daytod < 15)
#	($year == 1582 and $month == 10 and $daytod <  5)
} 

#| just a small factor, but shows up a lot
#sub aplusb(@val) { [+] first-diffs(@val) }

#| 3.3  (p 24)
#sub interpolate3($factor, @val) {
#	# need to error-check: make sure @val.elems == 3
#	my $nc = $factor * second-diffs(@val)[0];
#	@val[1] + ($factor / 2) * (aplusb(@val) + $nc);
#}

#| 3.4  (p 25)
#sub extremum-value3(@val) {
#	# need to error-check: make sure @val.elems == 3
#	@val[1] - aplusb(@val)**2 / (8 * second-diffs(@val)[0]);
#}

#| 3.5  (p 25)
#sub extremum-argument3(@val) {
#	# need to error-check: make sure @val.elems == 3
#	- aplusb(@val) / (2 * second-diffs(@val)[0])
#}

#| 3.6  (p 26)  This one needs to be iterated.
#sub zero-value3($n, @val) {
#	# need to error-check: make sure @val.elems == 3
#	-2 * @val[1] / ( aplusb(@val) + second-diffs(@val) * $n)
#}
#sub iter-zero-value3($n, @val) {
#	# we're supposed to iterate until "the value for n no longer varies"
#	# so this recursive scheme is NOT the implementation we want
#	# XXX  bug, unfinished, not working yet, etc
#	do given $n {
#		when 0  { zero-value3(0) }
#		when 1  { zero-value3(zero-value3(0)) }
#		default { zero-value3(zero-value($n-1)) }
#	}
#}



###
# put the following bits in /t as .rakutest files
# (do this when you move the sub definitions into /lib)
###
.say for ' ', "test jd";

#| p. 61, values are 1957-10-04.81 (time of launch, Sputnik 1)
#|                    333-01-27, 12 noon
say (jd(1957, 10, 4.81), jd(333, 1, 27 + tod(12, 0, 0)));
#| and just to double-check
my $h = 0.81 * 24;
my $m = ($h - $h.floor) * 60;
my $s = ($m - $m.floor) * 60;
for $h, $m { $_ .= floor }
say (DateTime.new(1957, 10,  4, $h, $m, $s).julian-date,
     DateTime.new( 333,  1, 27, 12,  0,  0).julian-date);

=begin comment
ours prints out 2436116.31 and 1842713
which is an exact match to what Meeus prints on p. 61, except that he adds 
a .0 to the second one, which we should but we're not tracking precision yet

Eight further pieces of test data are given on p. 62, which we should
certainly put into a .rakutest file

I'm glad I added the double-check though, because Raku's built-in
julian-date method is off by one from the result for the year 333.
So where's the bug?  There is no bug: the way I've set things up here,
DateTime.julian-date is interpreting a retroleptic Gregorian, while
Meeus's jd() is interpreting a Julian calendar date.
=end comment

printf "%f\n%f\n", jd(333, 1, 27 + tod(12, 0, 1)), 
	DateTime.new( 333, 1, 27, 12,  0,  1).julian-date;
		   




#.say for ' ', "test extremum-value3 and extremum-argument3";

#| p. 25, values are Sun-Mars distances in AU, for May 12, 16, & 20.
my Rat @data3_5 = 1.3814294, 1.3812213, 1.3812453;  
#.say for extremum-value3(@data3_5), extremum-argument3(@data3_5);


=begin comment
We want time of passage through perihelion, and distance at perihelion.
Meeus p. 25 gives 1.3812030       and 0.39660
  above output is 1.3812030466555 and 0.396596; 

AGAIN, we need proper sigfig handling, but the basic implementation
seems to work.

=end comment

