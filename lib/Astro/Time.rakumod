unit module Astro::Time:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
# JD routines -- just for comparison, as Raku already implements these for us
#
# The subroutine header references are formula number and page number in
# Meeus 1998. Everything in this file is from Chapter 7, "Julian Day"
#
# Probably will add Chapter 10, "Dynamical Time and Universal Time"
# to this module as well (in which case it might get renamed) because we are
# usually going from Gregorian and UT to JD and TD (see below) in one go, and
# likewise from JD in TD to Gregorian in UT.

=begin comment
Meeus makes the following distinction:
JD is the UT1 count in natural (variable-length) nycthemera
JDE is the TD count in fixed nycthemera of exactly 86400 s (SI) each
(Meeus uses TD to stand in for both TT and TDB, not distinguishing these two.)

(So expressions in Julian centuries will correspond to JDE, not JD.)
JDE stands for "Julian day - Ephemeris", as in Ephemeris Time, which
is what we used to call TT. For the difference between UT1 and TT,
∆T tables need consulting: currently ∆T ~ 69 s

In the algorithm as written out in the book
* INT is explicitly defined as .floor (however, the algorithm given
  does not apply INT to any negative numbers, so we don't actually
  make any use of this stipulation).

* per p. 59 of the book, no dates are ever recorded as 1582-10-05 nor
  1582-10-14, nor any of the days between the two. Ephemerides that
  cover the 16th c. CE are expected to normalize accordingly. (And
  this means that while we use 1582-10-08T12 below, we could just as
  easily have used any date within this range.)
* In the year argument, use 0 for 1 BCE, use -1 for 2 BCE, etc.

=end comment

constant J2000 := 2451545.0;

#| 7.1  (p 61)  probably want to subtract J2000 from this too
sub jd( Int  $year is copy, Int  $month is copy = 1, Real $day = 1,
        Real $hour = 0,     Real $minute = 0,        Real $second = 0
--> Real ) is export {
        if $year < -4712 { fail "Meeus's JD algorithm invalid before 4713 BCE" }
        if $month < 3 {
                $year--;
                $month += 12;
        }
        my constant YEARLEN  := 365.25;
        my constant MONTHLEN :=  30.6;
        my $gregorian-adjustment =
                $year*YEARLEN + $month*MONTHLEN + $day < 578140
             ?? 0
             !! do with ($year/100).floor { 2 - $_ + ($_/4).floor };

          ( YEARLEN * ($year  + 4716)).floor
        + (MONTHLEN * ($month +    1)).floor
        +              $day
        + ((($second/60) + $minute)/60 + $hour)/24
        + $gregorian-adjustment
        - 1524.5
}

sub jc( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0 ) is export {
        ( jd( $y, $mo, $d, $h, $m, $s ) - J2000 ) / 36525
}

sub jmil( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0 ) is export {
        ( jd( $y, $mo, $d, $h, $m, $s ) - J2000 ) / 365250
}

sub jmyr( $y, $mo = 1, $d = 1, $h = 0, $m = 0, $s = 0 ) is export {
        ( jd( $y, $mo, $d, $h, $m, $s ) - J2000 ) / 3652500
}

#| day of week (p 65)
our sub day-of-week( Real $jd --> Int ) {
        my $jf = $jd.floor;
        $jf += ($jd - $jf < 0.5) ?? 1 !! 2;
        $jf % 7
}

# vi: expandtab shiftwidth=8
