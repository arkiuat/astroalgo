unit module Math::Horner:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;

# each of these horner-* subs returns a function to compute a polynomial with the given
# coefficients using Horner's method (Meeus 1998, ch 1, p 11)
# Examples:
#       horner-polynomial( [$a, $b, $c, $d, $e, $f] )
# returns the quintic function
#       sub ($x) { $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f)))) }
#
#       horner-polynomial( [$a, $b, $c] )
# returns the quadratic function
#       sub ($x) { $a + $x * ($b + $x * $c) }

#| generic version to handle higher-degree polynomials than quintics
sub horner-polynomial( @coeff --> Sub ) is export {
        sub ($x) {
                my $accum = @coeff.pop;
                for @coeff.reverse {
                        $accum *= $x;
                        $accum += $_;
                }
                $accum
        }
}

# these specific named versions provide compiler error-checking on arg count
# XXX write unit tests for each of these XXX
# (I've done some unit-testing by hand in the repl, and both implementations
# shown (one commented out) return the same results, so our horner-polynomial
# abstraction is not the problem)

sub horner-linear($a, $b --> Sub ) is export {
        horner-polynomial( [$a, $b] )
}

sub horner-quadratic($a, $b, $c --> Sub ) is export {
        horner-polynomial( [$a, $b, $c] )
}

sub horner-cubic($a, $b, $c, $d --> Sub ) is export {
        horner-polynomial( [$a, $b, $c, $d] )
}

sub horner-quartic($a, $b, $c, $d, $e --> Sub ) is export {
        horner-polynomial( [$a, $b, $c, $d, $e] )
}

sub horner-quintic($a, $b, $c, $d, $e, $f --> Sub ) is export {
        horner-polynomial( [$a, $b, $c, $d, $e, $f] )
}

# if the above routines go away in favor of the below ones, copy
# the comments over before deleting the above

#| { $a + $x * $b }
sub hlinear($x, $a, $b ) is export {
        &(horner-polynomial( [$a, $b] ))($x)
}

#| { $a + $x * ($b + $x * $c) }
sub hquadratic($x, $a, $b, $c ) is export {
        &(horner-polynomial( [$a, $b, $c] ))($x)
}

#| { $a + $x * ($b + $x * ($c + $x * $d)) }
sub hcubic($x, $a, $b, $c, $d ) is export {
        &(horner-polynomial( [$a, $b, $c, $d] ))($x)
}

#| { $a + $x * ($b + $x * ($c + $x * ($d + $x * $e))) }
sub hquartic($x, $a, $b, $c, $d, $e ) is export {
        &(horner-polynomial( [$a, $b, $c, $d, $e] ))($x)
}

#| { $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f))) }
sub hquintic($x, $a, $b, $c, $d, $e, $f ) is export {
        &(horner-polynomial( [$a, $b, $c, $d, $e, $f] ))($x)
}

sub h6polynom($x, $a, $b, $c, $d, $e, $f, $g ) is export {
        &(horner-polynomial( [$a, $b, $c, $d, $e, $f, $g] ))($x)
}

sub h7polynom($x, $a, $b, $c, $d, $e, $f, $g, $h ) is export {
        &(horner-polynomial( [$a, $b, $c, $d, $e, $f, $g, $h] ))($x)
}

# convenience functions (deg-quadratic, etc may be added soon)


sub angle-polynomial( $T,       #= TT in some appropriate fraction of JDE from appropriate epoch
                      $unit,    #= unit of angle that Horner-fxn's coefficients are calibrated for
                      &horner   #= a return-val of one of the horner-* subs defined above
--> Math::Angle ) is export {
        do given $unit {
                when /deg/ { Math::Angle.new( :deg( &horner( $T ) ) ) }
                when /sec/ { Math::Angle.new( :sec( &horner( $T ) ) ) }
                # add other units as needed: is there a better way to call :$unit directly?
        }
}

sub deg-linear( $T, $a, $b --> Math::Angle ) is export {
        angle-polynomial( $T, 'deg', horner-linear($a, $b) )
}

sub deg-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        angle-polynomial( $T, 'deg', horner-cubic($a, $b, $c, $d) )
}

# not actually used yet, just an example
sub sec-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        angle-polynomial( $T, 'sec', horner-cubic($a, $b, $c, $d) )
}

# vi: expandtab shiftwidth=8
