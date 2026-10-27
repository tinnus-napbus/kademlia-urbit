import {useId, useState} from 'react';
import {agents, type Agent, type Json, type Page, type Row, type Settings} from './types';
import {inspect, configure, errorText} from './api';
import {useQuery} from './useQuery';
import {help, label, normalize, durations, editableSettings, resetSetting} from './settings';
import {displayValue} from './format';
import './settings.css';

const sections=['Overview','Peers','Local announcements','Replicas','Activity','Settings'] as const;
type Section=typeof sections[number];
const titles:Record<Agent,string>={kademlia:'Routing network','content-routing':'Content routing','content-discovery':'Topic discovery'};
function Copy({text}:{text:string}){
 const [copied,setCopied]=useState(false);
 return <button className="copy" title="Copy value" onClick={()=>{void navigator.clipboard.writeText(text).then(()=>setCopied(true),()=>setCopied(false));}}>{copied?'Copied':'Copy'}</button>;
}
function Value({value,field=''}:{value:Json|undefined;field?:string}){
 if(value===undefined || value===null)return <span className="muted">—</span>;
 if(typeof value==='boolean')return <span>{value?'Yes':'No'}</span>;
 if(typeof value==='object')return <details><summary>{Array.isArray(value)?value.length+' items':'Details'}</summary>
 {Array.isArray(value)?<ul>{value.map((item,i)=><li key={i}><Value value={item} field={field}/></li>)}</ul>:<Fields row={value}/>}</details>;
 const text=String(value);
 const formatted=displayValue(value,field);
 return <span className="value"><span title={text} style={/^[\d\s.,]+$/.test(formatted)?{whiteSpace:'nowrap',overflowWrap:'normal'}:undefined}>{formatted}</span>{text.length>18&&<Copy text={text}/>}</span>;
}
function Fields({row}:{row:Row}){
 return <dl className="metrics">{Object.entries(row).map(([key,value])=><div key={key}><dt>{label(key)}</dt><dd><Value value={value} field={key}/></dd></div>)}</dl>;
}
function Status({error,loading,updated,refresh}:{error:string;loading:boolean;updated?:Date;refresh:()=>void}){
 return <div className="status"><span role="status">{error?<span className="error">Unavailable: {error}</span>:loading?'Loading…':updated?'Updated '+updated.toLocaleTimeString():'Not loaded'}</span><button onClick={refresh} disabled={loading}>Refresh</button></div>;
}
function OverviewCard({agent}:{agent:Agent}){
 const q=useQuery('summary/'+agent,()=>inspect<Row>(agent,'summary'),5000);
 return <article className="panel"><div className="panel-title"><h2>{titles[agent]}</h2><code>%{agent}</code></div>
 <Status {...q}/><Fields row={q.data||{}}/>
 {!q.data&&!q.loading&&<p className="muted">This agent may not be running, or its admin interface is not installed.</p>}</article>;
}
function ConfigForm({agent,onlySeeds=false}:{agent:Agent;onlySeeds?:boolean}){
 const q=useQuery('settings/'+agent,()=>inspect<Settings>(agent,'settings'));
 const defaults=useQuery('defaults/'+agent,()=>inspect<Settings>(agent,'defaults'));
 const formId=useId();
 const [draft,setDraft]=useState<Settings>();
 const [busy,setBusy]=useState(false);
 const [message,setMessage]=useState('');
 const current=draft||(q.data&&editableSettings(q.data));
 const defaultValues=defaults.data&&editableSettings(defaults.data);
 function reset(key:string){
  if(!current||!defaults.data)return;
  setDraft(resetSetting(current,defaults.data,key));
  setMessage(label(key)+' reset in draft. Apply settings to save.');
 }
 async function save(){
  if(!q.data||!current)return;
  setBusy(true);setMessage('');
  try{
   const value=normalize(current);
   await configure(agent,q.data,value);
   setDraft(undefined);q.refresh();setMessage('Applied. Reading back current settings.');
  }catch(e){setMessage('Not applied: '+errorText(e)+' If settings changed elsewhere, reload and reapply your edits.');}
  finally{setBusy(false);}
 }
 return <article className="panel settings-panel"><div className="panel-title"><h2>{onlySeeds?'Bootstrap ships':titles[agent]}</h2><code>%{agent}</code></div>
 <Status {...q} refresh={()=>{if(!draft||window.confirm('Discard unsaved edits and reload?')){setDraft(undefined);q.refresh();}}}/>
 {onlySeeds&&<p>These are bootstrap candidates, not a list of currently connected peers. Use one ship per line.</p>}
 {defaults.error&&<div className="status"><span className="error">Defaults unavailable: {defaults.error}</span><button onClick={defaults.refresh} disabled={defaults.loading}>Retry defaults</button></div>}
 {current&&<form onSubmit={e=>{e.preventDefault();void save();}}>
 <div className="fields">{Object.entries(current).filter(([key])=>!onlySeeds||key==='seeds').map(([key,value])=><div className="setting" key={key}><div className="setting-info"><label htmlFor={formId+'-'+key}>{label(key)}</label>
 <small>{help[key]||'Ships used to start or replenish discovery.'}{durations.has(key)&&' Use 30s, 5m, 12h or 1d 6h.'}{key==='max-record-bytes'&&' Size in bytes.'}</small></div>
 {key==='seeds'?<textarea id={formId+'-'+key} rows={4} value={(value as string[]).join('\n')} onChange={e=>setDraft({...current,[key]:e.target.value.split(/[\s,]+/).filter(Boolean)})} placeholder="~zod"/>
 :key==='verbosity'?<select id={formId+'-'+key} value={value as string} onChange={e=>setDraft({...current,[key]:e.target.value})}>{['off','info','debug'].map(x=><option key={x}>{x}</option>)}</select>
 :<input id={formId+'-'+key} value={value as string} spellCheck={false} inputMode={durations.has(key)?'text':'numeric'} onChange={e=>setDraft({...current,[key]:e.target.value})}/>}
 <div className="setting-default"><small>Default: {defaultValues?.[key]===undefined?'—':Array.isArray(defaultValues[key])?(defaultValues[key] as string[]).join(', ')||'No bootstrap ships':defaultValues[key]}</small>
 <button type="button" aria-label={'Reset '+label(key)+' to default'} disabled={busy||!defaultValues||defaultValues[key]===undefined||JSON.stringify(value)===JSON.stringify(defaultValues[key])} onClick={()=>reset(key)}>Reset to default</button></div>
 </div>)}</div>
 <div className="actions"><button className="primary" disabled={busy||!draft} type="submit">{busy?'Applying…':'Apply settings'}</button><button type="button" disabled={!draft||busy} onClick={()=>{setDraft(undefined);setMessage('');}}>Discard edits</button><span role="status">{message}</span></div>
 </form>}</article>;
}
function RecordDetails({agent,collection,id}:{agent:Agent;collection:string;id:string}){
 const [cursor,setCursor]=useState(collection==='claims'?'start':'0');
 const q=useQuery('detail/'+agent+'/'+collection+'/'+id+'/'+cursor,()=>inspect<Page>(agent,collection+'/'+encodeURIComponent(id)+'/'+cursor+'/50'));
 return <div className="detail-box"><Status {...q}/>{q.data?.active&&<div>Active delivery: <Value value={q.data.active}/></div>}{q.data?.items.map((row,i)=><Fields key={i} row={row}/>)}
 {q.data?.next&&<button onClick={()=>setCursor(q.data!.next!)}>Next detail page</button>}
 <p className="muted">Bounded preview: signatures and payloads are omitted. Locator lists show at most eight entries; paths show at most sixteen segments, each limited to 128 bytes.</p></div>;
}
function ListView({agent,collection,automatic=false}:{agent:Agent;collection:string;automatic?:boolean}){
 const [cursors,setCursors]=useState(['start']);
 const [expanded,setExpanded]=useState<string>();
 const cursor=cursors[cursors.length-1];
 const q=useQuery('list/'+agent+'/'+collection+'/'+cursor,()=>inspect<Page>(agent,collection+'/'+cursor+'/'+(collection==='peers'?'10':'50')),automatic?5000:0);
 let rows=q.data?.items||[];
 if(collection==='peers')rows=rows.flatMap(bucket=>(['live','replacements'] as const).flatMap(roster=>{
  const entries=bucket[roster] as Row[];
  return entries.map(entry=>({...entry,roster,bucket:String(bucket.prefix)+' / '+bucket.depth,refreshed:bucket.refreshed}));
 }));
 const columns=[...new Set(rows.flatMap(row=>Object.keys(row)))];
 return <article className="panel"><div className="panel-title"><h2>{label(collection)}</h2><code>%{agent}</code></div><Status {...q} refresh={()=>{if(cursors.length>1)setCursors(['start']);else q.refresh();setExpanded(undefined);}}/>
 <p className="muted">{collection==='peers'?'Last contact and failure counts are observations, not online/offline guarantees. Pages contain up to ten buckets.':'Live view; records can change between pages. Refresh starts from the first page.'}</p>
 <div className="table-scroll"><table><thead><tr>{columns.map(key=><th key={key}>{label(key)}</th>)}{['replicas','claims','delivery'].includes(collection)&&<th>Inspect</th>}</tr></thead>
 <tbody>{rows.map((row,index)=><tr key={index}>{columns.map(key=><td key={key}><Value value={row[key]} field={key}/></td>)}{['replicas','claims','delivery'].includes(collection)&&<td><button onClick={()=>setExpanded(String(row.key||row.content||row.peer))}>Records</button></td>}</tr>)}</tbody></table></div>
 {q.data&&rows.length===0&&<div className="empty"><strong>Nothing here yet</strong><p>No entries in this view at the last refresh.</p></div>}
 {expanded&&<section><div className="panel-title"><h3>Details <code>{expanded}</code></h3><button onClick={()=>setExpanded(undefined)}>Close</button></div><RecordDetails key={expanded} agent={agent} collection={collection==='replicas'?'records':collection==='delivery'?'deliveries':'claims'} id={expanded}/></section>}
 <div className="pager"><button disabled={cursors.length<2||q.loading} onClick={()=>{setCursors(cursors.slice(0,-1));setExpanded(undefined);}}>Previous</button><span>Page {cursors.length}</span><button disabled={!q.data?.next||q.loading} onClick={()=>{setCursors([...cursors,q.data!.next!]);setExpanded(undefined);}}>Next</button></div>
 </article>;
}
export default function App(){
 const [section,setSection]=useState<Section>('Overview');
 const [agent,setAgent]=useState<Agent>('content-routing');
 const [collection,setCollection]=useState('origins');
 function navigate(next:Section){setSection(next);setCollection(next==='Activity'?'active':'origins');if(next!=='Activity'&&agent==='kademlia')setAgent('content-routing');}
 const collections=section==='Activity'?['active','pending','completed','delivery']:agent==='content-routing'?['claims','names','origins']:['topics','origins'];
 return <div className="shell"><aside><a className="brand" href="/apps/kademlia/"><span className="brand-symbol">K</span><span>Kademlia<small>NETWORK CONTROL</small></span></a>
 <nav aria-label="Main">{sections.map((item,i)=><button className={section===item?'selected':''} key={item} onClick={()=>navigate(item)}><span>0{i+1}</span>{item}</button>)}</nav><div className="sidebar-note"><span className="dot"/>Local ship<code>{window.ship?'~'+window.ship.replace(/^~/,''):'Authenticated session'}</code><a href="/apps/grid/">Back to Landscape ↗</a></div></aside>
 <main><header><div className="eyebrow">KADEMLIA / ADMINISTRATION</div><h1>{section}</h1><p>{section==='Overview'?'A view into your ship’s routing and discovery services.':section==='Local announcements'?'Metadata originated by this ship. Content bytes remain with the publishing applications.':section==='Replicas'?'Leased metadata held for the network—not copies of the content itself.':section==='Activity'?'Current work and retained results. This is not a historical activity log.':section==='Settings'?'Configure each shared service independently. Changes affect all apps using it.':'Bootstrap candidates and the contacts learned through discovery.'}</p></header>
 {section==='Overview'&&<><div className="notice">Summaries refresh every five seconds while this page is visible. Inventory views load on demand.</div><div className="overview">{agents.map(app=><OverviewCard key={app} agent={app}/>)}</div></>}
 {section==='Settings'&&agents.map(app=><ConfigForm key={app} agent={app}/>)}
 {section==='Peers'&&<><ConfigForm agent="kademlia" onlySeeds/><ListView agent="kademlia" collection="peers"/></>}
 {['Local announcements','Replicas','Activity'].includes(section)&&<><div className="toolbar"><label>Service<select value={agent} onChange={e=>{setAgent(e.target.value as Agent);setCollection(section==='Activity'?'active':'origins');}}>{agents.filter(a=>section==='Activity'||a!=='kademlia').map(a=><option key={a} value={a}>{titles[a]}</option>)}</select></label>
 {section!=='Replicas'&&<label>View<select value={collection} onChange={e=>setCollection(e.target.value)}>{collections.map(x=><option key={x} value={x}>{label(x)}</option>)}</select></label>}</div>
 <ListView key={section+agent+collection} agent={agent} collection={section==='Replicas'?'replicas':collection} automatic={section==='Activity'}/></>}
 <footer>Admin interface v1 · Configuration & inspection only · No destructive controls</footer>
 </main></div>;
}
