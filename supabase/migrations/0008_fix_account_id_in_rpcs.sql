-- SuBeautyAPP: agrega p_account_id a las RPCs de cobro para actualizar fin_accounts.balance_gs

-- ── complete_appointment ────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.complete_appointment(
  p_appointment_id uuid,
  p_payment_status text,
  p_amount_gs bigint DEFAULT NULL,
  p_account_id uuid DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  a public.appointments%rowtype;
  v_amount bigint;
  v_default_account uuid;
BEGIN
  IF public.get_my_role() NOT IN ('admin','stylist') THEN
    RAISE EXCEPTION 'No autorizado';
  END IF;
  IF p_payment_status NOT IN ('paid','reminder','debt') THEN
    RAISE EXCEPTION 'Estado de pago invalido';
  END IF;

  SELECT * INTO a FROM public.appointments WHERE id = p_appointment_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Cita inexistente'; END IF;

  v_amount := COALESCE(NULLIF(p_amount_gs, 0), a.total_amount_gs);
  IF v_amount IS NULL OR v_amount <= 0 THEN
    RAISE EXCEPTION 'Defini el monto en Gs. para cerrar la cita';
  END IF;

  UPDATE public.appointments
    SET status = 'completed', payment_status = p_payment_status, total_amount_gs = v_amount
    WHERE id = p_appointment_id;

  IF p_payment_status = 'paid' THEN
    IF p_account_id IS NULL THEN
      SELECT id INTO v_default_account FROM public.fin_accounts
        WHERE is_active AND type = 'cash' ORDER BY created_at LIMIT 1;
    ELSE
      v_default_account := p_account_id;
    END IF;

    INSERT INTO public.transactions (type, amount_gs, appointment_id, account_id, description, device_recorded_at, created_by)
    VALUES ('income', v_amount, a.id, v_default_account, 'Cobro de cita', now(), auth.uid());

    IF v_default_account IS NOT NULL THEN
      UPDATE public.fin_accounts SET balance_gs = balance_gs + v_amount WHERE id = v_default_account;
    END IF;

  ELSIF p_payment_status = 'reminder' THEN
    INSERT INTO public.payment_reminders (client_id, appointment_id, amount_gs, note, created_by)
    VALUES (a.client_id, a.id, v_amount, 'Pagara despues', auth.uid());
  ELSE
    INSERT INTO public.debts (client_id, appointment_id, original_amount_gs, remaining_amount_gs,
      status, reminder_interval_days, next_reminder_at, created_by)
    VALUES (a.client_id, a.id, v_amount, v_amount, 'open', 3, now() + interval '3 days', auth.uid());
  END IF;
END;
$$;

-- ── apply_debt_payment ──────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.apply_debt_payment(
  p_debt_id uuid,
  p_amount_gs bigint,
  p_account_id uuid DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  d public.debts%rowtype;
  v_default_account uuid;
BEGIN
  IF public.get_my_role() NOT IN ('admin','stylist') THEN
    RAISE EXCEPTION 'No autorizado';
  END IF;
  IF p_amount_gs IS NULL OR p_amount_gs <= 0 THEN
    RAISE EXCEPTION 'El abono debe ser mayor a cero';
  END IF;

  SELECT * INTO d FROM public.debts WHERE id = p_debt_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Deuda inexistente'; END IF;
  IF d.status = 'paid' THEN RAISE EXCEPTION 'La deuda ya esta saldada'; END IF;
  IF p_amount_gs > d.remaining_amount_gs THEN
    RAISE EXCEPTION 'El abono excede el saldo pendiente';
  END IF;

  IF p_account_id IS NULL THEN
    SELECT id INTO v_default_account FROM public.fin_accounts
      WHERE is_active AND type = 'cash' ORDER BY created_at LIMIT 1;
  ELSE
    v_default_account := p_account_id;
  END IF;

  INSERT INTO public.transactions (type, amount_gs, appointment_id, debt_id, account_id, description, device_recorded_at, created_by)
  VALUES ('income', p_amount_gs, d.appointment_id, d.id, v_default_account, 'Abono de deuda', now(), auth.uid());

  IF v_default_account IS NOT NULL THEN
    UPDATE public.fin_accounts SET balance_gs = balance_gs + p_amount_gs WHERE id = v_default_account;
  END IF;

  UPDATE public.debts SET
    remaining_amount_gs = d.remaining_amount_gs - p_amount_gs,
    status = CASE WHEN d.remaining_amount_gs - p_amount_gs = 0 THEN 'paid' ELSE 'partial' END,
    next_reminder_at = CASE WHEN d.remaining_amount_gs - p_amount_gs = 0 THEN NULL
      ELSE COALESCE(next_reminder_at, now() + (reminder_interval_days || ' days')::interval) END
  WHERE id = p_debt_id;
END;
$$;

-- ── settle_payment_reminder ─────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.settle_payment_reminder(
  p_reminder_id uuid,
  p_account_id uuid DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  r public.payment_reminders%rowtype;
  v_default_account uuid;
BEGIN
  IF public.get_my_role() NOT IN ('admin','stylist') THEN
    RAISE EXCEPTION 'No autorizado';
  END IF;

  SELECT * INTO r FROM public.payment_reminders WHERE id = p_reminder_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Recordatorio inexistente'; END IF;
  IF r.status <> 'pending' THEN RAISE EXCEPTION 'El recordatorio ya fue procesado'; END IF;

  IF p_account_id IS NULL THEN
    SELECT id INTO v_default_account FROM public.fin_accounts
      WHERE is_active AND type = 'cash' ORDER BY created_at LIMIT 1;
  ELSE
    v_default_account := p_account_id;
  END IF;

  INSERT INTO public.transactions (type, amount_gs, appointment_id, account_id, description, device_recorded_at, created_by)
  VALUES ('income', r.amount_gs, r.appointment_id, v_default_account, 'Cobro de recordatorio', now(), auth.uid());

  IF v_default_account IS NOT NULL THEN
    UPDATE public.fin_accounts SET balance_gs = balance_gs + r.amount_gs WHERE id = v_default_account;
  END IF;

  UPDATE public.payment_reminders SET status = 'paid' WHERE id = p_reminder_id;
END;
$$;

REVOKE ALL ON FUNCTION public.complete_appointment(uuid, text, bigint, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.apply_debt_payment(uuid, bigint, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.settle_payment_reminder(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.complete_appointment(uuid, text, bigint, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.apply_debt_payment(uuid, bigint, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.settle_payment_reminder(uuid, uuid) TO authenticated;
