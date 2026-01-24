unit module Math::Horner:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;

# each of these horner-* subs returns a function to compute a polynomial with the given
# coefficients using Horner's method (Meeus 1998, ch 1, p 11)

# Examples:
#
# horner-polynomial( [$a, $b, $c, $d, $e, $f] )        returns the quintic function
# sub ($x) { $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f)))) }
#
# horner-polynomial( [$a, $b, $c] )         returns the quadratic function
# sub ($x) { $a + $x * ($b + $x * $c) }

#| generic version to handle higher-degree polynomials than quintics
sub horner-polynomial(@coeff) is export {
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

sub horner-quintic($a, $b, $c, $d, $e, $f) is export {
        horner-polynomial( [$a, $b, $c, $d, $e, $f] )
}

sub horner-quartic($a, $b, $c, $d, $e) is export {
        horner-polynomial( [$a, $b, $c, $d, $e] )
}

sub horner-cubic($a, $b, $c, $d) is export {
        horner-polynomial( [$a, $b, $c, $d] )
}

sub horner-quadratic($a, $b, $c) is export {
        horner-polynomial( [$a, $b, $c] )
}

sub horner-linear($a, $b) is export {
        horner-polynomial( [$a, $b] )
}

# all the functions below return a Math::Angle object

sub angle-polynomial( $T,       #= TT in some appropriate multiple of JDE from appropriate epoch
                      $unit,    #= unit of angle that Horner-fxn's coefficients are calibrated for
                      &horner   #= a return-val of one of the horner-* subs defined above
--> Math::Angle ) is export {
        do given $unit {
                when /deg/ { Math::Angle.new( :deg( &horner( $T ) ) ) }
                when /sec/ { Math::Angle.new( :sec( &horner( $T ) ) ) }
        }
}

sub deg-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        Math::Angle.new(:deg(
                &(horner-cubic($a, $b, $c, $d))( $T )
        ))
}

sub deg-linear( $T, $a, $b --> Math::Angle ) is export {
        Math::Angle.new(:deg(
                &(horner-linear($a, $b))( $T )
        ))
}

sub sec-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        Math::Angle.new(:sec(
                &(horner-cubic($a, $b, $c, $d))( $T )
        ))
}

# vi: expandtab shiftwidth=8
