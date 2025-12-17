# Math::Precision - prevent false precision by tracking significant figures

see also initial discussion at https://irclogs.raku.org/raku/2025-12-14.html

## DISTINCTIONS

We have to distinguish between two different kinds of numbers:
1. exact numbers e. g. definitional conversion ratios
2. measured numbers

Exact numbers have no effect on the precision of the result of a
calculation: some people think of this as exact numbers having
infinite precision.

In measured numbers, we have to track two different kinds of precision:
1. post-radix precision, affecting addition
2. total precision, affecting multiplication

These can both be encoded as integers (counting digits,
whether binary, decimal, or what-have-you). An inflexible rule
is: 

    post-radix precision <= total precision 

The two are equal to one another only when there are no non-zero 
digits before the radix point.

## RULES

### Addition Rule (including subtraction)

Determine the place values of the least significant digits of
each addend. The largest of these (maximum could be a tie) is the place
value of the least significant digit of the result. 

Short form: largest epsilon wins.

### Multiplication Rule (including division)

Determine the total precision (number of significant digits) of each of 
the factors. The smallest of these (minimum could be a tie) is
the total precision of the result. 

Short form: lowest precision wins.

### Rounding Rule

The only non-obvious one is that if the highest-place-valued
digit to be dropped is a 5 with only zero digits after it, we
"round toward even": that is, we truncate if the digit preceding
the 5 is even, and we round up if the digit preceding the 5 is
odd.

We will need to roll our own implementation of this because I
think Raku usually rounds 5 upward, and while Raku's behavior
might be constrainable toward downward and zero-ward rounding of
5s, I don't think there's any implementation of even-ward in the
language yet.

Making the rounding rules user-configurable options is something
that needs to wait until after we have a minimal working
implementation.

## DEFINITIONS

### On Input

For the last significant digit, we have two cases:

1. only zero digits to the right of the radix point: last 
   significant digit is ambiguous: it might be the last non-zero
   digit shown, or it might be any of the zero digits preceding
   the radix point. Scientific notation is one way to
   disambiguate this, but using that in Raku literals forces
   interpretation as a Num (float).
2. any non-zero digit to the right of the radix point: last 
   significant digit is the last digit shown (whether zero or not)
   (Note however, that Raku requires us to terminate Rat literals
   (that happen to have integer values) with a non-significant .0
   which should not be interpreted as significant.  Will this cause
   problems?)

Epsilon (see below), the indicator of some noise in the final
digit, would a 5 in the place of the last significant digit,
preceded only by zero digits.

The first significant digit is always the first non-zero digit
stated. (Cases like rktcal's reflong must be postponed until
after we have an initial minimal implementation.)

Finally, we need a way to designate a number as exact
(effectively infinite precision) e. g. exact (definitional)
conversion ratios.

### On Output

The only tricky bit here is forcing the output of significant
trailing zero-digits after the radix point, and this can be done
with sprintf. (Again, don't address weird edge cases like
rktcal's reflong until after we have a minimal working
implementation.)

## DECIMAL vs. BINARY considerations

Tracking decimal digits is going to be much simpler than
tracking binary digits.  However, it complicates the question of
the final "some-noise-allowed" digit, because in fact this will
be a single bit, and decimal digits map ambiguously to between 3
and 4 bits each. 

Using binary instead of decimal does NOT free us from having to
pick a rule about how to round in the case when only a final digit
needs to be rounded and it happens to be a 5.  In binary, half the
cases are like this: either 
* we have a 0 to be rounded off, and we truncate it, or 
* we have a 1 to be rounded off, and rounding toward even means
  truncating it if the preceding digit is 0 or promoting it if the
  preceding digit is 1.)

    0.0010 rounds to 0.001 
    0.0011 rounds to 0.010 (dec 0.1875: up to 0.25, not down to 0.125)
    0.0100 rounds to 0.010
    0.0101 rounds to 0.011 (dec 0.3125: down to 0.25, not up to 0.375)
    0.0110 rounds to 0.011
    0.0111 rounds to 0.100 (dec 0.4375: up to 0.5, not down to 0.375)

## Representations 

First preference is to not touch the representation, just tuck
it into the object as originally read, along with the counts of 
post-radix and total precision, either specified in the source,
or else surmised by the input algorithm.

Steve suggested using FatRat as the internal precision. This
raises error-checking concerns; if I did this, I'd at least want
to provide a configuration variable saying how big is too big,
because I don't think the failure modes associated with running
out of memory this way are all the pleasant. Of course it would
have to be user-configurable, because different users have
different resources.  (At overflow, presumably we'd fall back to
Num, just like simple Rat, except that we would continue to keep
track of both precision counts.)

## from EARLIER DRAFT (delete if duped above, save below if needed)

we need to have a class that can take Rat, Int, or Num values and tracks
precision on input (.new) and output (.gist etc), so that we can
overload + - * / and any other operators of interest (as well as adding another multi to the .round method)

In this class, we only do rounding in .gist and other output
methods.  No rounding is ever applied to internally stored data.
(Basically, anything requiring rounding back to actually significant
digits during an internal calculation is outside of our scope:
users of our module can implement by inserting an I/O cycle as
part of the computation.) Also and furthermore, Kahan quotes the
following "During all intermediate computations carry at least
somewhat more than twice as many sig.  digits as have been stored
in the data and are desired from the results." and says "This
recipe protects against embarrassment due to roundoff except in
direly pathological cases." So my specification of no internal
intermediate rounding should be nice and safe for anyone who is
starting with no more than 6 or 7 significant decimal digits (since
15 to 17 decimals is the max that f64 AKA double-precision, the
standard Raku Num format, supports), or a lot more than that if
purely Rat/FatRat math can be adhered to.

The class needs to track both which bits are significant, and also
from this information, determine what the furthest rightward
significant bit is in additions and subtractions.

Note some special notations: 500.0 would indicate four significant
digits, and 500 (by default interpretation) only 1, so 500.  is
allowed to show three (not four) significant digits.  But how do
we show 500 with two significant digits?  For unambiguous input
and output, we need to repurpose scientific notation, which Raku
normally restricts to Num (float) literals.  We need to use strings
with our own scientific notation to accurate convey precision
information, but which strings are not invariably treated as NumStr,
but read in as Rat or Int whenever that is possible (i.  e.  always
read into narrowest type).

So FIRST, let's list all the properties the class needs to support:

1. the ability to indicate that a number is exact (which we treat as a 
   infinite precision so that it doesn't drag down the precision of a result).
2. an internal representation similar to scientific notation, but also able 
   to represent Rat and Int as well as Num.
3. so we need a significand/mantissa field, an exponent field, a boolean 
   exactness flag, and a type field (enum Int, Rat, Num) 


SECOND, things the class should NOT try to do:
1. prevent naked numbers.  If you do a purely dimensionless
   treatment of precision (which really has nothing to do with
   units), it can be used in a wider variety of applications that
   roll their own naked-number prevention...
2. do error-tracking; just maintain stated precision
3. handle complex numbers. Any such would be built on top of this.
4. 

### Questions about how to represent precision

In many Raku built-ins an argument often referred to as "precision"
is actually an epsilon, as in the argument to class Num's .Rat
method.  Similar is the "precision" argument to role Real's .round
method.

It's unclear how to map these directly to a count of significant
figures, but it is clear that they bear no relationship to the
number of significant figures *before* the radix point, but only
to those after.  It also seems clear that this kind of "precision"
is of great interest when tracking precisions through additions
and subtractions, where the maximum that we must not exceed is the
number of digits after the radix point, not the total number of
significant digits.


## saved from EARLIER DRAFT

We always treat all input data as if it were a measured quantity; 
think about whether there would ever be any exceptions to this, and
how to handle them if so. (EXCEPTION: need to indicate when a
number is exact, not measured, and therefore "infinite
precision")

(YAGNI Question: are there situations in which we need to input
significant leading zeroes?  If so, change this input definition
accordingly.  Put off addressing this until after you have an
initial implementation)
