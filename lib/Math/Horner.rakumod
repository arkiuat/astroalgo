unit module Math::Horner:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;

# each of these returns a function to compute a polynomial with the given
# coefficients using Horner's method (Meeus 1998, ch 1, p 11)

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

sub horner-quintic($a, $b, $c, $d, $e, $f) is export {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f))))
        }
}

sub horner-quartic($a, $b, $c, $d, $e) is export {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * $e)))
        }
}

sub horner-cubic($a, $b, $c, $d) is export {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * $d))
        }
}

sub horner-quadratic($a, $b, $c) is export {
        sub ($x) {
                $a + $x * ($b + $x * $c)
        }
}

sub horner-linear($a, $b) is export {
        sub ($x) {
                $a + $x * $b
        }
}

#| polynomial-on-jc assumes that all horner polynomials return a result in
#| degrees, which is almost always the case for those given in Meeus 1998
sub polynomial-on-jc( $jc,      #= Julian centuries, TD (JDE/36525), from appropriate epoch
                      &horner   #= a return-val of one of the horner-* subs defined above
--> Math::Angle ) is export {
        Math::Angle.new( :deg( &horner( $jc ) ) )
}


sub cubic-on-jc( $jc, $a, $b, $c, $d --> Math::Angle ) is export {
        Math::Angle.new(:deg(
                &(horner-cubic($a, $b, $c, $d))( $jc )
        ))
}

sub linear-on-jc( $jc, $a, $b --> Math::Angle ) is export {
        Math::Angle.new(:deg(
                &(horner-linear($a, $b))( $jc )
        ))
}

# vi: expandtab shiftwidth=8
