import react from '@vitejs/plugin-react';
import { urbitPlugin } from '@urbit/vite-plugin-urbit';
import { defineConfig, loadEnv, type PluginOption } from 'vite';
export default defineConfig(({mode}) => ({
  base: '/apps/kademlia/',
  plugins: [
    // The plugin ships Vite 4 declarations; its runtime hooks work with Vite 6.
    urbitPlugin({base:'kademlia', target:loadEnv(mode, process.cwd(), '').SHIP_URL || 'http://localhost:8080', changeOrigin:true, secure:false}) as PluginOption[],
    react(),
    {name:'remove-unused-desk-script', transformIndexHtml:{order:'post', handler:(html:string)=>html.replace(/\s*<script src="\/desk\.js"><\/script>/,'')}}
  ],
  build: {target:'es2022'}
}));
