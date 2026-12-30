import { registerRootComponent } from 'expo';
import { useEffect, useState } from 'react';
import { Pressable, Text, View } from 'react-native';

// good, or one deliberate fault. Fixed when the JavaScript is bundled.
const MODE = process.env.EXPO_PUBLIC_SELFTEST_MODE || 'good';
if (MODE === 'crash') throw new Error('selftest: crash at launch');

function App() {
  const [taps, setTaps] = useState(0);
  useEffect(() => {
    if (MODE === 'late-crash') setTimeout(() => { throw new Error('selftest: crash after rendering'); }, 4000);
  }, []);
  if (MODE === 'blank') return <View style={{ flex: 1, backgroundColor: 'white' }} />;
  return (
    <View style={{ flex: 1, backgroundColor: 'white', alignItems: 'center', justifyContent: 'center', gap: 24 }}>
      <Text style={{ fontSize: 24 }}>{MODE === 'wrong-text' ? 'Something else' : 'Platform self-test (ready)'}</Text>
      <Pressable onPress={() => setTaps(taps + 1)} style={{ padding: 16, backgroundColor: '#ddd' }}>
        <Text style={{ fontSize: 20 }}>Tap me</Text>
      </Pressable>
      <Text style={{ fontSize: 20 }}>{`Taps: ${taps}`}</Text>
    </View>
  );
}
registerRootComponent(App);
