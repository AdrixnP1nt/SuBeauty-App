import * as Notifications from 'expo-notifications';
import * as Device from 'expo-device';
import Constants from 'expo-constants';
import { Platform } from 'react-native';
import { supabase } from './supabase';
import { buildDailyAgendaMessage } from '../utils/dateHelpers';

Notifications.setNotificationHandler({
  handleNotification: async () => ({ shouldShowAlert: true, shouldPlaySound: true, shouldSetBadge: false }),
});

export async function registerForPush(): Promise<void> {
  if (!Device.isDevice) return;
  const { status: existing } = await Notifications.getPermissionsAsync();
  let final = existing;
  if (existing !== 'granted') {
    const { status } = await Notifications.requestPermissionsAsync();
    final = status;
  }
  if (final !== 'granted') return;
  if (Platform.OS === 'android') {
    await Notifications.setNotificationChannelAsync('agenda', { name: 'Agenda del salón', importance: Notifications.AndroidImportance.HIGH });
  }
  const token = (
    await Notifications.getExpoPushTokenAsync({
      projectId: Constants.expoConfig?.extra?.eas?.projectId as string | undefined,
    })
  ).data;
  const userId = (await supabase.auth.getSession()).data.session?.user.id;
  if (userId) {
    await supabase.from('profiles').update({ push_token: token }).eq('id', userId);
  }
}

/** Agenda la notificación diaria consolidada 07:30 y la recalcula con las clientas de hoy. */
export async function scheduleDailyAgendaNotification(
  todayAppointments: { full_name: string; starts_at: string }[]
): Promise<void> {
  const { body } = buildDailyAgendaMessage(todayAppointments);
  await Notifications.cancelAllScheduledNotificationsAsync();
  await Notifications.scheduleNotificationAsync({
    content: { title: 'Agenda del día', body },
    trigger: {
      type: Notifications.SchedulableTriggerInputTypes.CALENDAR,
      hour: 7,
      minute: 30,
      repeats: true,
    } as Notifications.CalendarTriggerInput,
  });
}
