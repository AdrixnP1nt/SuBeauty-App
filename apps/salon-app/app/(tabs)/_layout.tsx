import { Tabs } from 'expo-router';
import { CalendarDays, Home, PiggyBank, Users } from 'lucide-react-native';
import { colors } from '../../src/theme';

export default function TabsLayout() {
  return (
    <Tabs
      screenOptions={{
        headerShown: false,
        tabBarActiveTintColor: colors.gold,
        tabBarInactiveTintColor: colors.textMuted,
        tabBarStyle: { backgroundColor: colors.carbon, borderTopColor: colors.carbon },
      }}
    >
      <Tabs.Screen name="index" options={{ title: 'Inicio', tabBarIcon: ({ color }) => <Home size={20} color={color} /> }} />
      <Tabs.Screen name="agenda" options={{ title: 'Agenda', tabBarIcon: ({ color }) => <CalendarDays size={20} color={color} /> }} />
      <Tabs.Screen name="finanzas" options={{ title: 'Finanzas', tabBarIcon: ({ color }) => <PiggyBank size={20} color={color} /> }} />
      <Tabs.Screen name="clientas" options={{ title: 'Clientas', tabBarIcon: ({ color }) => <Users size={20} color={color} /> }} />
    </Tabs>
  );
}
