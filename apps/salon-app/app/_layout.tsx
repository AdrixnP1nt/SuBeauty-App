import React, { useEffect } from 'react';
import { Stack, Redirect } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { useSession, useMyProfile } from '../src/hooks/useAuth';
import { registerForPush } from '../src/lib/notifications';

const queryClient = new QueryClient({ defaultOptions: { queries: { retry: 1, refetchOnWindowFocus: false } } });

function AuthGate({ children }: { children: React.ReactNode }) {
  const { data: session, isLoading } = useSession();
  useMyProfile();

  useEffect(() => {
    if (session?.user) void registerForPush();
  }, [session?.user?.id]);

  if (isLoading) return null;
  if (!session) return <Redirect href="/(auth)/login" />;
  return <>{children}</>;
}

export default function RootLayout() {
  return (
    <QueryClientProvider client={queryClient}>
      <SafeAreaProvider>
        <StatusBar style="light" />
        <AuthGate>
          <Stack screenOptions={{ headerShown: false }}>
            <Stack.Screen name="(auth)" />
            <Stack.Screen name="(tabs)" />
          </Stack>
        </AuthGate>
      </SafeAreaProvider>
    </QueryClientProvider>
  );
}
