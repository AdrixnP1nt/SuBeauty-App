import { jsx as _jsx, Fragment as _Fragment, jsxs as _jsxs } from "react/jsx-runtime";
import { useEffect } from 'react';
import { Stack, Redirect } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { useSession, useMyProfile } from '../src/hooks/useAuth';
import { registerForPush } from '../src/lib/notifications';
const queryClient = new QueryClient({ defaultOptions: { queries: { retry: 1, refetchOnWindowFocus: false } } });
function AuthGate({ children }) {
    const { data: session, isLoading } = useSession();
    useMyProfile();
    useEffect(() => {
        if (session?.user)
            void registerForPush();
    }, [session?.user?.id]);
    if (isLoading)
        return null;
    if (!session)
        return _jsx(Redirect, { href: "/(auth)/login" });
    return _jsx(_Fragment, { children: children });
}
export default function RootLayout() {
    return (_jsx(QueryClientProvider, { client: queryClient, children: _jsxs(SafeAreaProvider, { children: [_jsx(StatusBar, { style: "light" }), _jsx(AuthGate, { children: _jsxs(Stack, { screenOptions: { headerShown: false }, children: [_jsx(Stack.Screen, { name: "(auth)" }), _jsx(Stack.Screen, { name: "(tabs)" })] }) })] }) }));
}
