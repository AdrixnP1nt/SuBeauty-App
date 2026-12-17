/**
 * Utilidades compartidas para manejo de Guaraníes (Gs.) sin decimales.
 * Unica fuente de verdad compartida entre salon-app (Fase 1) y client-app (Fase 2).
 */
export function formatGs(amount: number | null | undefined): string {
  const safeInt = Math.trunc(Number.isFinite(Number(amount)) ? Number(amount) : 0);
  const digits = Math.abs(safeInt).toString();
  const grouped = digits.replace(/\B(?=(\d{3})+(?!\d))/g, '.');
  return `${safeInt < 0 ? '-' : ''}Gs. ${grouped}`;
}

export function parseGsInput(raw: string): number {
  const digitsOnly = raw.replace(/\D/g, '');
  if (!digitsOnly) return 0;
  return parseInt(digitsOnly, 10);
}

export function assertAmountGs(amount: number): number {
  const int = Math.trunc(amount);
  if (!Number.isFinite(int) || int <= 0) {
    throw new Error('El monto en Gs. debe ser un entero mayor a cero.');
  }
  return int;
}
