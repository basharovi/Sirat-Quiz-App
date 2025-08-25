# Pricing Plan Hierarchy - Resolve Rules

This file explains, step by step, how to decide the final price of a
product (Each, Box, Case).

------------------------------------------------------------------------

## Steps to Resolve Product Price

1.  **Choose which level to look at first**
    -   Order of priority (top wins):
        -   Child Item Override
        -   Child Category Override
        -   Parent Item Override
        -   Parent Category Override
2.  **Check for a direct override**
    -   If the pack (Each / Box / Case) has a direct override price, use
        it.
    -   That price is final. No markup added.
3.  **If the pack has no direct override → use the smaller pack in the
    same place**
    -   Example: Box missing but Each is there → Box price = Each × 48.
    -   Case missing but Box is there → Case price = Box × 10.
    -   Always scale from the smaller pack. Never go upward (can't make
        Each from Case).
4.  **Work out all packs in the same source**
    -   If Each is overridden → build Box and Case from Each.
    -   If Box is overridden → build Case from Box, Each falls back to
        base rule.
    -   If Case only is overridden → Each and Box use base rule.
5.  **If no override at all → use Base Rule**
    -   Base Rule = Cost × (1 + markup %).
    -   Parent always has a markup rule.
    -   Child can have its own markup, or "SameAsParent".
6.  **If rule = SameAsParent**
    -   Just copy the parent's price for that pack (including parent's
        markup).
7.  **When both Item and Category exist at same level**
    -   Item Override wins over Category Override.
8.  **Child vs Parent**
    -   Child override always wins over parent override.

------------------------------------------------------------------------

## Quick Example

-   Cost of Each = \$1.00
-   Parent rule = Cost + 20%
-   Child override: Category Each = \$1.50

Result: - Each = \$1.50 (child override) - Box = \$72.00 (1.50 × 48) -
Case = \$720.00 (1.50 × 480)

Parent's Case override is ignored, because child override wins.

------------------------------------------------------------------------
