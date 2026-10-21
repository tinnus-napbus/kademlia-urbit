// One request at a time. No background polling while hidden or offline.
export function refreshLoop(load:()=>Promise<void>, visible:()=>boolean, interval:number,
  schedule:(fn:()=>void, ms:number)=>ReturnType<typeof setTimeout> = setTimeout,
  cancel:(id:ReturnType<typeof setTimeout>)=>void = clearTimeout) {
  let stopped=false, busy=false, timer:ReturnType<typeof setTimeout>|undefined;
  const run=async()=>{
    if(stopped || busy || !visible()) return;
    if(timer!==undefined) cancel(timer);
    busy=true;
    try { await load(); }
    finally {
      busy=false;
      if(!stopped && interval>0 && visible()) timer=schedule(()=>{void run();},interval);
    }
  };
  return {run, stop:()=>{stopped=true; if(timer!==undefined) cancel(timer);}};
}
