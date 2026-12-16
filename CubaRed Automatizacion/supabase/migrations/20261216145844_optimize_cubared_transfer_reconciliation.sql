CREATE OR REPLACE FUNCTION private.reconcile_cubared_transfer_events()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'private'
AS $function$
DECLARE
  v_event public.cubared_transfer_events%rowtype;
  v_request public.store_plan_requests%rowtype;
  v_count integer;
  v_request_id uuid;
  v_expiry timestamptz;
  v_processed integer := 0;
BEGIN
  -- Serialize reconciliation so one transfer/request pair cannot be consumed twice.
  PERFORM pg_advisory_xact_lock(hashtextextended('cubared-transfer-reconciliation', 0));

  -- Only queue events that already have at least one pending request candidate.
  -- Unmatched events remain stored, but do not occupy the first 500 slots.
  FOR v_event IN
    SELECT e.*
    FROM public.cubared_transfer_events e
    WHERE e.match_status = 'PENDING'
      AND e.recipient_verified = true
      AND EXISTS (
        SELECT 1
        FROM public.store_plan_requests r
        WHERE r.status = 'pending'
          AND r.payment_transaction_number IS NOT NULL
          AND upper(btrim(r.payment_transaction_number)) = e.transaction_reference
          AND r.amount_cup = e.amount_cup
      )
    ORDER BY e.server_received_at ASC, e.id ASC
    FOR UPDATE OF e SKIP LOCKED
    LIMIT 500
  LOOP
    SELECT count(*), (array_agg(r.id))[1]
      INTO v_count, v_request_id
    FROM public.store_plan_requests r
    WHERE r.status = 'pending'
      AND r.payment_transaction_number IS NOT NULL
      AND upper(btrim(r.payment_transaction_number)) = v_event.transaction_reference
      AND r.amount_cup = v_event.amount_cup;

    IF v_count = 1 THEN
      SELECT * INTO v_request
      FROM public.store_plan_requests
      WHERE id = v_request_id AND status = 'pending'
      FOR UPDATE;

      IF FOUND THEN
        v_expiry := CASE v_request.billing_period
          WHEN 'monthly' THEN now() + interval '1 month'
          WHEN 'annual' THEN now() + interval '1 year'
          ELSE NULL
        END;

        UPDATE public.stores
        SET plan_id = v_request.plan_id,
            plan_period = v_request.billing_period,
            plan_status = 'active',
            plan_started_at = now(),
            plan_expires_at = v_expiry
        WHERE id = v_request.store_id;

        IF FOUND THEN
          UPDATE public.store_plan_requests
          SET status = 'approved',
              reviewed_at = now(),
              reviewed_by = NULL
          WHERE id = v_request.id AND status = 'pending';

          IF FOUND THEN
            UPDATE public.cubared_transfer_events
            SET match_status = 'MATCHED',
                matched_request_id = v_request.id,
                matched_at = now()
            WHERE id = v_event.id;
            v_processed := v_processed + 1;
          END IF;
        END IF;
      END IF;
    ELSIF v_count > 1 THEN
      UPDATE public.cubared_transfer_events
      SET match_status = 'AMBIGUOUS'
      WHERE id = v_event.id;
      v_processed := v_processed + 1;
    END IF;
  END LOOP;

  RETURN v_processed;
END;
$function$;
