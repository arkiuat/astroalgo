unit class Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;
#unit module Math::Precision:ver<0.1.0>:auth<codeberg:arkiuat>;

# definitions of constants, subs, and classes go here
#         constants and classes are "our" by default
#         subs are "my" but can be exported

# exactness (as in defining conversion ratios, etc) indicated 
# by Inf values in .precision and .epsilon

has $!in;
has $!value is built;
has $!precision is built;  #= total precision, tracked in products/factors
has $!epsilon is built;    #= post-radix precision tracked in sums/diffs

submethod TWEAK(Str :$in, Bool :$exact = False) {
        $!in = $in;
        my ($preradix, $postradix) = $in.split(/\./);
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
        $!value = +$in;
}

method value() { $!value }
method epsilon() { $!epsilon }
method precision() { $!precision }
method orig() { $!in }
