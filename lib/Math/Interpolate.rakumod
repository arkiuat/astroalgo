unit module Math::Interpolate:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
# The subroutine header references are
# formula number and page number in Meeus 1998.
# Everything in this file is from Chapter 3, Interpolation

# LET'S FIGURE OUT HOW TO HANDLE SIGNIFICANT FIGURES CORRECTLY
# probably going to develop a Math::Precision module

#| 3.1  (p 23)
sub  first-diffs( @y --> List ) {
        |@y.rotor( 2 => -1 ).map({ .[1] - .[0] })
}
sub second-diffs( @y --> List ) {
        first-diffs(first-diffs(@y))
}
#| just a small factor, but shows up a lot
sub aplusb(@val) { [+] first-diffs(@val) }

#|[ interpolate3 - formula 3.3  (p 24)
   The $factor parameter is the interpolating factor n (in the book)
   If the value y of the function is required for value x of the argument,
   we have
        $factor = x - x2
   in units of the tabular interval. That is,
   $factor is positive if x > x2 (for a value later than the middle value) and
              negative if x < x2 (for an earlier value).
   If y2 has been correctly chosen, then $factor will be between -0.5 and 0.5,
   although this routine will work for all values of $factor between -1 and 1.
        See t/03-interpolate.rakutest for examples of use.
]
sub interpolate3($factor, @val) is export {
        if @val < 3 { fail "interpolation requires at least 3 values" }
        my $nc = $factor * second-diffs(@val)[0];
        @val[1] + ($factor / 2) * (aplusb(@val) + $nc);
}

#| 3.4  (p 25)
sub extremum-value3(@val) is export {
        if @val < 3 { fail "interpolation requires at least 3 values" }
        @val[1] - aplusb(@val)**2 / (8 * second-diffs(@val)[0]);
}

#| 3.5  (p 25)
sub extremum-argument3(@val) is export {
        if @val < 3 { fail "interpolation requires at least 3 values" }
        - aplusb(@val) / (2 * second-diffs(@val)[0])
}

=begin comment
#| 3.6  (p 26)  This one needs to be iterated.
sub zero-value3($n, @val) {
        if @val < 3 { fail "interpolation requires at least 3 values" }
        -2 * @val[1] / ( aplusb(@val) + second-diffs(@val) * $n
}
sub iter-zero-value3($n, @val) {
        # we're supposed to iterate until "the value for n no longer varies"
        # so this recursive scheme is NOT the implementation we want
        # XXX  bug, unfinished, not working yet, etc
        do given $n {
                when 0  { zero-value3(0) }
                when 1  { zero-value3(zero-value3(0)) }
                default { zero-value3(zero-value($n-1)) }
        }
}
=end comment


# My first version had a lot of strict type-checking for Rat,
# but these will pretty much produce Rat when fed Rat, and
# Rat is mostly what we'll be feeding them. We can add that
# back later if needed, but to do strict return-type checking,
# we have to return an array, and that would interfere with
# laziness which might come in handy someday.

# vi: expandtab shiftwidth=8
