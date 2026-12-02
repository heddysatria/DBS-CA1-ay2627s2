-- Review functions. Run in the ecommerce database.
-- Re-running replaces these functions. It does not change existing rows.

BEGIN;

-- Create one review for a member and product
CREATE OR REPLACE FUNCTION public.create_review(
    p_member_id INTEGER,
    p_product_id INTEGER,
    p_rating NUMERIC,
    p_review_text TEXT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    new_review_id INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.member
        WHERE id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Member does not exist.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.product
        WHERE id = p_product_id
    ) THEN
        RAISE EXCEPTION 'Product does not exist.';
    END IF;

    -- NUMERIC avoids rounding a decimal such as 4.5 into an integer.
    IF p_rating IS NULL
        OR p_rating <> trunc(p_rating)
        OR p_rating < 1
        OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number from 1 to 5.';
    END IF;

    IF p_review_text IS NULL
        OR char_length(btrim(p_review_text, E' \t\n\r\f')) = 0 THEN
        RAISE EXCEPTION 'Review text is required.';
    END IF;

    IF char_length(p_review_text) > 2000 THEN
        RAISE EXCEPTION 'Review text must be 2000 characters or fewer.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.sale_order AS o
        JOIN public.sale_order_item AS i
            ON i.sale_order_id = o.id
        WHERE o.member_id = p_member_id
        AND i.product_id = p_product_id
        AND o.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can review this product only after a completed order that includes it.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.review
        WHERE member_id = p_member_id
        AND product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You have already reviewed this product.';
    END IF;

    INSERT INTO public.review (member_id, product_id, rating, review_text)
    VALUES (p_member_id, p_product_id, p_rating::INTEGER, p_review_text)
    RETURNING id INTO new_review_id;

    RETURN new_review_id;
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'You have already reviewed this product.';
END;
$$;

COMMIT;
