-- Review and comment tables. Run once in the ecommerce database.
-- If a statement fails, run ROLLBACK; in this window. A second run does not delete rows.

BEGIN;

-- Review table
CREATE TABLE public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    rating INTEGER NOT NULL,
    review_text TEXT NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_review_member FOREIGN KEY (member_id) REFERENCES public.member(id),
    CONSTRAINT fk_review_product FOREIGN KEY (product_id) REFERENCES public.product(id),
    CONSTRAINT uq_review_member_product UNIQUE (member_id, product_id),
    CONSTRAINT chk_review_rating CHECK (rating >= 1 AND rating <= 5),
    CONSTRAINT chk_review_text CHECK (
        char_length(review_text) <= 2000
        AND char_length(btrim(review_text, E' \t\n\r\f')) > 0
    )
);

-- Comment table
CREATE TABLE public.comment (
    id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    parent_comment_id INTEGER,
    comment_text TEXT NOT NULL,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    -- Delete all comments when a review is deleted
    CONSTRAINT fk_comment_review FOREIGN KEY (review_id) REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id) REFERENCES public.member(id),
    CONSTRAINT uq_comment_id_review UNIQUE (id, review_id),
    -- Ensure replies belong to the same review
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id, review_id) REFERENCES public.comment(id, review_id),
    CONSTRAINT chk_comment_not_self_parent CHECK (parent_comment_id IS NULL OR parent_comment_id <> id),
    CONSTRAINT chk_comment_text CHECK (
        (
            is_deleted = FALSE
            AND comment_text <> '[comment deleted]'
            AND char_length(comment_text) <= 1000
            AND char_length(btrim(comment_text, E' \t\n\r\f')) > 0
        )
        OR (is_deleted = TRUE AND comment_text = '[comment deleted]')
    )
);

-- Lookup by product, review and parent comment
CREATE INDEX idx_review_product_id ON public.review(product_id);
CREATE INDEX idx_comment_review_id ON public.comment(review_id);
CREATE INDEX idx_comment_parent_review ON public.comment(parent_comment_id, review_id);

COMMIT;
