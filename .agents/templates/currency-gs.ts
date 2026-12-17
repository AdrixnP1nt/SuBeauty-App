/**
 * Utilidades compartidas para manejo de Guaraníes (Gs.) sin decimales.
 */
export function formatGs(amount: number): string {
  const safeInt = Math.round(Number.isFinite(amount) ? amount : 0);
  const formatted = new Intl.NumberFormat('es-PY', {
    maximumFractionDigits: 0,
  }).format(safeInt);
  return `Gs. ${formatted}`;
}

export function parseGsInput(raw: string): number {
  const digitsOnly = raw.replace(/\D/g, '');
  if (!digitsOnly) return 0;
  return parseInt(digitsOnly, 10);
}
