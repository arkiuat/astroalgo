unit class Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;

# ALSO NEED TO THINK ABOUT HOW WE CAN USE THIS WITH MATH::ANGLE
# maybe make it a role?
# Then a plain instantiation could just have a regular numeric attribute to
# track the sig figs of while, and another instantiation doing this same role
# could have a Math::Angle attribute to keep track of.

# exactness (as in defining conversion ratios, etc) indicated
# by Inf values in .precision and .epsilon
#
# next steps: handle and test for exact values
# define infix:<+>, infix:<->, infix:<*>, infix:</>
# write tests for all of the above
#
# https://github.com/moritz/json/blob/master/lib/JSON/Tiny/Grammar.pm
# makes me think that perhaps all intaken values should be parsed
# into value, precision, and epsilon components with a grammar
#
# I'm also thinking of four intake multi methods, with params typed
# as coercions: Str(Int), Str(Rat), Str(Num), and of course Str.
# The strings taken in through these four could then be fed to
# the appropriate grammar.

has $!orig;
has $!value is built;
has $!precision is built;  #= total precision, tracked in products/factors
has $!epsilon is built;    #= post-radix precision tracked in sums/diffs

submethod TWEAK(Str :$orig, Bool :$exact = False) {
        $!orig = $orig;
        my ($preradix, $postradix) = $orig.split(/\./);
        with $postradix {
                $!precision = .chars;
                $!epsilon = 1 / 10 ** .chars;
        }
        else {
                $!precision = 0;
                $!epsilon = 1
        }
        with $preradix {
                s/^0+//;
                $!precision += $!epsilon == 1 ?? .subst(/0+$/, '').chars
                                              !! .chars
        }
        $!value = +$orig;
}

method value() { $!value }
method epsilon() { $!epsilon }
method precision() { $!precision }
method orig() { $!orig }

# vi: shiftwidth=8
unit class Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;

# ALSO NEED TO THINK ABOUT HOW WE CAN USE THIS WITH MATH::ANGLE
# maybe make it a role?
# Then a plain instantiation could just have a regular numeric attribute to
# track the sig figs of while, and another instantiation doing this same role
# could have a Math::Angle attribute to keep track of.

# exactness (as in defining conversion ratios, etc) indicated
# by Inf values in .precision and .epsilon
#
# next steps: handle and test for exact values
# define infix:<+>, infix:<->, infix:<*>, infix:</>
# write tests for all of the above
#
# https://github.com/moritz/json/blob/master/lib/JSON/Tiny/Grammar.pm
# makes me think that perhaps all intaken values should be parsed
# into value, precision, and epsilon components with a grammar
#
# I'm also thinking of four intake multi methods, with params typed
# as coercions: Str(Int), Str(Rat), Str(Num), and of course Str.
# The strings taken in through these four could then be fed to
# the appropriate grammar.

has $!orig;
has $!value is built;
has $!precision is built;  #= total precision, tracked in products/factors
has $!epsilon is built;    #= post-radix precision tracked in sums/diffs

submethod TWEAK(Str :$orig, Bool :$exact = False) {
        $!orig = $orig;
        my ($preradix, $postradix) = $orig.split(/\./);
        with $postradix {
                $!precision = .chars;
                $!epsilon = 1 / 10 ** .chars;
        }
        else {
                $!precision = 0;
                $!epsilon = 1
        }
        with $preradix {
                s/^0+//;
                $!precision += $!epsilon == 1 ?? .subst(/0+$/, '').chars
                                              !! .chars
        }
        $!value = +$orig;
}

method value() { $!value }
method epsilon() { $!epsilon }
method precision() { $!precision }
method orig() { $!orig }

# vi: expandtab shiftwidth=8
