const DAYS = ['DOMINGO', 'LUNES', 'MARTES', 'MIERCOLES', 'JUEVES', 'VIERNES', 'SABADO'];
export const TZ = 'America/Asuncion';

const pad = (n: number) => String(n).padStart(2, '0');

export function localDayBounds(): { start: Date; end: Date } {
  const start = new Date(new Date().toLocaleString('en-US', { timeZone: TZ }));
  start.setHours(0, 0, 0, 0);
  const end = new Date(start);
  end.setDate(end.getDate() + 1);
  return { start, end };
}

export function timeGs(iso: string): string {
  const d = new Date(new Date(iso).toLocaleString('en-US', { timeZone: TZ }));
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function dateGs(iso: string): string {
  const d = new Date(new Date(iso).toLocaleString('en-US', { timeZone: TZ }));
  return `${pad(d.getDate())}/${pad(d.getMonth() + 1)}/${d.getFullYear()}`;
}

/** Formato estricto de la notificación diaria consolidada. */
export function buildDailyAgendaMessage(
  appts: { full_name: string; starts_at: string }[]
): { title: string; body: string } {
  const now = new Date(new Date().toLocaleString('en-US', { timeZone: TZ }));
  const title = `HOY ${DAYS[now.getDay()]} ${pad(now.getDate())}/${pad(now.getMonth() + 1)}/${now.getFullYear()} - Agendas`;
  const lines = appts.map((a) => `    ${a.full_name} - horario ${timeGs(a.starts_at)}`);
  const body = `${title}\nClientas:\n${lines.length ? lines.join('\n') : '    Sin clientas agendadas hoy'}`;
  return { title, body };
}
