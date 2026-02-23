unit module Math::Horner:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
# calculating utilities including but not limited to Horner polynomials

# Each of these horner-* subs returns a function to compute a polynomial
# with the given coefficients using Horner's method (Meeus 1998, ch 1,
# p 11). Examples:
#     horner-polynomial( [$a, $b, $c, $d, $e, $f] )
# returns the quintic function
#     sub($x) { $a + $x *($b + $x *($c + $x *($d + $x *($e + $x * $f)))) }
#
#     horner-polynomial( [$a, $b, $c] )
# returns the quadratic function
#     sub ($x) { $a + $x * ($b + $x * $c) }

#| generic version to handle higher-degree polynomials than quintics
sub horner-polynomial( @coeff is copy --> Sub ) is export {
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

sub h10polynom($x, $a, $b, $c, $d, $e, $f, $g, $h, $i, $j, $k ) is export {
        &(horner-polynomial( [$a, $b, $c, $d, $e, $f, $g, $h, $i, $j, $k] ))($x)
}

# convenience functions (deg-quadratic, etc may be added soon)

#| Given a non-normalized number of degrees, return normalized angle.
sub norm-deg( Real $deg --> Math::Angle ) is export {
        Math::Angle.new(:rad(
                Math::Angle.new(:deg( $deg )).normalize(:range(POSITIVE))
        ))
}

#| Given a non-normalized number of arcseconds, return normalized angle.
sub norm-sec( Real $sec --> Math::Angle ) is export {
        Math::Angle.new(:rad(
                Math::Angle.new(:sec( $sec )).normalize(:range(POSITIVE))
        ))
}

#| I think maybe these two have to go

#| just like norm-deg(hlinear()) except deg-linear() does not normalize
sub deg-linear( $T, $a, $b --> Math::Angle ) is export {
        Math::Angle.new( :deg( hlinear($T, $a, $b)) )
}

#| just like norm-deg(hcubic()) except deg-cubic() does not normalize
sub deg-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        Math::Angle.new( :deg( hcubic($T, $a, $b, $c, $d)) )
}

# These next two are not actually used yet, just examples.

#| just like norm-sec(hcubic()) except sec-cubic() does not normalize
sub sec-cubic( $T, $a, $b, $c, $d --> Math::Angle ) is export {
        Math::Angle.new( :sec( hcubic($T, $a, $b, $c, $d)) )
}

# vi: expandtab shiftwidth=8
