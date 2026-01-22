unit module Math::Horner:ver<0.1.0>:auth<codeberg:arkiuat>;

# each of these returns a function to compute a polynomial with the given
# coefficients using Horner's method (Meeus 1998, ch 1, p 11)

sub horner-quintic ($a, $b, $c, $d, $e, $f) {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * ($e + $x * $f))))
        }
}

sub horner-quartic ($a, $b, $c, $d, $e) {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * ($d + $x * $e)))
        }
}

sub horner-cubic ($a, $b, $c, $d) {
        sub ($x) {
                $a + $x * ($b + $x * ($c + $x * $d))
        }
}

sub horner-quadratic ($a, $b, $c) {
        sub ($x) {
                $a + $x * ($b + $x * $c)
        }
}

#| this last one is probably overkill, get rid of it if not used
sub horner-linear ($a, $b) {
        sub ($x) {
                $a + $x * $b
        }
}

# vi: expandtab shiftwidth=8
