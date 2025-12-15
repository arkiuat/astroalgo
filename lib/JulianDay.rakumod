unit module JulianDay:ver<0.1.0>:auth<codeberg:arkiuat>;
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
--> Real ) is export {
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

sub tod( Int $hour, Int $minute, Real $second --> Real ) is export { 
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
