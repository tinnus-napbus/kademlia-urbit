import {useEffect, useRef, useState} from 'react';
import {errorText} from './api';
import {refreshLoop} from './refresh';
export function useQuery<T>(key:string, load:()=>Promise<T>, interval=0) {
  const [data,setData]=useState<T>();
  const [error,setError]=useState('');
  const [loading,setLoading]=useState(false);
  const [updated,setUpdated]=useState<Date>();
  const refresh=useRef<()=>void>(()=>{});
  useEffect(()=>{
    let active=true;
    setData(undefined); setError(''); setUpdated(undefined);
    const loop=refreshLoop(async()=>{
      if(active) setLoading(true);
      try {const value=await load(); if(active){setData(value);setError('');setUpdated(new Date());}}
      catch(e){if(active)setError(errorText(e));}
      finally{if(active)setLoading(false);}
    },()=>document.visibilityState!=='hidden' && navigator.onLine,interval);
    const wake=()=>{void loop.run();};
    const offline=()=>{if(active)setError('Browser offline. Reconnecting when the network returns.');};
    refresh.current=wake;
    wake();
    document.addEventListener('visibilitychange',wake);
    window.addEventListener('online',wake);
    window.addEventListener('offline',offline);
    return ()=>{active=false;loop.stop();document.removeEventListener('visibilitychange',wake);window.removeEventListener('online',wake);window.removeEventListener('offline',offline);};
    // key describes the request; do not restart on each render.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  },[key,interval]);
  return {data,error,loading,updated,refresh:()=>refresh.current()};
}
