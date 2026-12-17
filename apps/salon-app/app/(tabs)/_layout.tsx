import { Tabs } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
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
      <Tabs.Screen name="index" options={{ title: 'Inicio', tabBarIcon: ({ color }) => <Ionicons name="home-outline" size={20} color={color} /> }} />
      <Tabs.Screen name="agenda" options={{ title: 'Agenda', tabBarIcon: ({ color }) => <Ionicons name="calendar-outline" size={20} color={color} /> }} />
      <Tabs.Screen name="finanzas" options={{ title: 'Finanzas', tabBarIcon: ({ color }) => <Ionicons name="wallet-outline" size={20} color={color} /> }} />
      <Tabs.Screen name="clientas" options={{ title: 'Clientas', tabBarIcon: ({ color }) => <Ionicons name="people-outline" size={20} color={color} /> }} />
    </Tabs>
  );
}
