import { jsx as _jsx, jsxs as _jsxs } from "react/jsx-runtime";
import { Tabs } from 'expo-router';
import { CalendarDays, Home, PiggyBank, Users } from 'lucide-react-native';
import { colors } from '../../src/theme';
export default function TabsLayout() {
    return (_jsxs(Tabs, { screenOptions: {
            headerShown: false,
            tabBarActiveTintColor: colors.gold,
            tabBarInactiveTintColor: colors.textMuted,
            tabBarStyle: { backgroundColor: colors.carbon, borderTopColor: colors.carbon },
        }, children: [_jsx(Tabs.Screen, { name: "index", options: { title: 'Inicio', tabBarIcon: ({ color }) => _jsx(Home, { size: 20, color: color }) } }), _jsx(Tabs.Screen, { name: "agenda", options: { title: 'Agenda', tabBarIcon: ({ color }) => _jsx(CalendarDays, { size: 20, color: color }) } }), _jsx(Tabs.Screen, { name: "finanzas", options: { title: 'Finanzas', tabBarIcon: ({ color }) => _jsx(PiggyBank, { size: 20, color: color }) } }), _jsx(Tabs.Screen, { name: "clientas", options: { title: 'Clientas', tabBarIcon: ({ color }) => _jsx(Users, { size: 20, color: color }) } })] }));
}
