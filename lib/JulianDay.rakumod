unit module JulianDay:ver<0.1.0>:auth<codeberg:arkiuat>;
# JD routines -- just for comparison, as Raku already implements these for us
#
# The subroutine header references are
# formula number and page number in Meeus 1998.
# Everything in this file is from Chapter 7, Julian Day

=begin comment
Meeus makes the following distinction:
JD is the UT1 count in natural (variable-length) nycthemera
JDE is the TD) count in fixed nycthemera of exactly 86400 s (SI) each
(Meeus uses TD to stand in for both TT and TDB, not distinguishing these two.)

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

#| 7.1  (p 61)  Not valid for years before -4712 ( = 4713 BCE)
sub jd( Int  $year  is copy,
        Int  $month is copy = 1,
        Real $day = 1, Real $hour = 0, Real $minute = 0, Real $second = 0
--> Real ) is export {
        if $year < -4712 { die "Meeus's JD algorithm invalid before 4713 BCE" }
        if $month < 3 {
                $year--;
                $month += 12;
        }
        #| per p. 59 of the book, no dates are ever recorded as 1582-10-05 nor 1582-10-14,
        #| nor any of the days between the two (so the 5 below could as easily be 15).
        #| Ephemerides that cover the 16th c. CE are expected to normalize accordingly.
        my $gregorian-adjustment = 0;
        if $year > 1582 or ( $year == 1582 and ( $month > 10 or ( $month == 10 and $day > 5 ) ) ) {
                with ($year/100).floor {
                        $gregorian-adjustment = 2 - $_ + ($_/4).floor
                }
        }

          (365.25 * ($year  + 4716)).floor
        + ( 30.6  * ($month +    1)).floor
        +            $day
        + ((($second/60) + $minute)/60 + $hour)/24
        + $gregorian-adjustment
        - 1524.5
}

sub tod( Int $hour, Int $minute, Real $second --> Real ) is export {
        ((($second/60) + $minute)/60 + $hour)/24
}

sub julian-calendar(Int $year, Int $month, Real $daytod --> Bool) {
        $year < 1582 or
        ($year == 1582 and $month < 10) or
        ($year == 1582 and $month == 10 and $daytod < 15)
#       ($year == 1582 and $month == 10 and $daytod <  5)
}

#| day of week (p 65)
our sub day-of-week( $jd ) {
        my $jf = $jd.floor;
        $jf += ($jd - $jf < 0.5) ?? 1 !! 2;
        $jf % 7
}

# vi: expandtab shiftwidth=8
