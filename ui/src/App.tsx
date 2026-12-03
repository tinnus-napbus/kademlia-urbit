import {useId, useState} from 'react';
import {agents, type Agent, type Json, type Page, type Row, type Settings} from './types';
import {inspect, configure, configureScheme, configureIntroduction, configureRecordBudget, errorText, schemeRows} from './api';
import {sharedSummary, inventoryPath, activityScope} from './scope';
import {introductionCommand, introductionTerm} from './introductions';
import {schemeCommand, isLocalBootstrap, type SchemeAction} from './schemes';
import {useQuery} from './useQuery';
import {help, label, normalize, durations, editableSettings, resetSetting} from './settings';
import {displayValue} from './format';
import './settings.css';
import './schemes.css';

const sections=['Overview','Schemes','Introductions','Peers','Local announcements','Replicas','Activity','Settings'] as const;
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
 <p className="muted">Shared service totals — all schemes.</p>
 <Status {...q}/><Fields row={sharedSummary(agent,q.data||{})}/>
 {!q.data&&!q.loading&&<p className="muted">This agent may not be running, or its admin interface is not installed.</p>}</article>;
}
function SchemeOverview({scheme}:{scheme:string}){
 const q=useQuery('scheme-summary/'+scheme,()=>inspect<Row>('kademlia',inventoryPath(scheme,'summary')),5000);
 return <article className="panel"><h2>Routing — %{scheme}</h2><Status {...q}/><Fields row={q.data||{}}/>
 {q.data&&isLocalBootstrap(q.data.joined===true,q.data['default-bootstraps']??q.data['default-bootstrap'],window.ship||'')&&<p className="notice">{'~'+(window.ship||'').replace(/^~/,'')} (this ship) is a default bootstrap peer. No connection to itself is required.</p>}
 {q.data?.joined===false&&<p className="muted">Client-only: this scheme has no retained local routing table.</p>}</article>;
}
function ConfigForm({agent}:{agent:string}){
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
 return <article className="panel settings-panel"><div className="panel-title"><h2>{titles[agent as Agent]||'Adapter queue limits'}</h2><code>%{agent}</code></div>
 <Status {...q} refresh={()=>{if(!draft||window.confirm('Discard unsaved edits and reload?')){setDraft(undefined);q.refresh();}}}/>
 <p className="muted">{!agents.includes(agent as Agent)?'Shared adapter limits across all schemes using this adapter.':'Shared agent settings across all schemes. Bootstrap ships are configured per scheme under Schemes. Explicit scheme record budgets override the default record-size limit below.'}</p>
 {defaults.error&&<div className="status"><span className="error">Defaults unavailable: {defaults.error}</span><button onClick={defaults.refresh} disabled={defaults.loading}>Retry defaults</button></div>}
 {current&&<form onSubmit={e=>{e.preventDefault();void save();}}>
 <div className="fields">{Object.entries(current).filter(([key])=>key!=='seeds').map(([key,value])=><div className="setting" key={key}><div className="setting-info"><label htmlFor={formId+'-'+key}>{label(key)}</label>
 <small>{help[key]||'Ships used to start or replenish discovery.'}{durations.has(key)&&' Use 30s, 5m, 12h or 1d 6h.'}{key==='max-record-bytes'&&' Size in bytes.'}</small></div>
 {key==='verbosity'?<select id={formId+'-'+key} value={value as string} onChange={e=>setDraft({...current,[key]:e.target.value})}>{['off','info','debug'].map(x=><option key={x}>{x}</option>)}</select>
 :<input id={formId+'-'+key} value={value as string} spellCheck={false} inputMode={durations.has(key)?'text':'numeric'} onChange={e=>setDraft({...current,[key]:e.target.value})}/>}
 <div className="setting-default"><small>Default: {defaultValues?.[key]===undefined?'—':Array.isArray(defaultValues[key])?(defaultValues[key] as string[]).join(', ')||'No bootstrap ships':defaultValues[key]}</small>
 <button type="button" aria-label={'Reset '+label(key)+' to default'} disabled={busy||!defaultValues||defaultValues[key]===undefined||JSON.stringify(value)===JSON.stringify(defaultValues[key])} onClick={()=>reset(key)}>Reset to default</button></div>
 </div>)}</div>
 <div className="actions"><button className="primary" disabled={busy||!draft} type="submit">{busy?'Applying…':'Apply settings'}</button><button type="button" disabled={!draft||busy} onClick={()=>{setDraft(undefined);setMessage('');}}>Discard edits</button><span role="status">{message}</span></div>
 </form>}</article>;
}
function RecordDetails({agent,collection,id}:{agent:string;collection:string;id:string}){
 const [cursor,setCursor]=useState(collection.endsWith('claims')?'start':'0');
 const q=useQuery('detail/'+agent+'/'+collection+'/'+id+'/'+cursor,()=>inspect<Page>(agent,collection+'/'+encodeURIComponent(id)+'/'+cursor+'/50'));
 return <div className="detail-box"><Status {...q}/>{q.data?.active&&<div>Active delivery: <Value value={q.data.active}/></div>}{q.data?.items.map((row,i)=><Fields key={i} row={row}/>)}
 {q.data?.next&&<button onClick={()=>setCursor(q.data!.next!)}>Next detail page</button>}
 <p className="muted">Bounded preview: signatures and payloads are omitted. Locator lists show at most eight entries; paths show at most sixteen segments, each limited to 128 bytes.</p></div>;
}
function ListView({agent,collection,automatic=false,scope='',filterScheme=''}:{agent:string;collection:string;automatic?:boolean;scope?:string;filterScheme?:string}){
 const peers=collection==='peers'||collection.endsWith('/peers');
 const claims=collection==='claims'||collection.endsWith('/claims');
 const detail=collection==='replicas'||claims||collection==='delivery';
 const scoped=collection.startsWith('scheme/');
 const [cursors,setCursors]=useState(['start']);
 const [expanded,setExpanded]=useState<string>();
 const cursor=cursors[cursors.length-1];
 const q=useQuery('list/'+agent+'/'+collection+'/'+cursor,()=>inspect<Page>(agent,collection+'/'+cursor+'/'+(peers?'10':'50')),automatic?5000:0);
 let rows=q.data?.items||[];
 if(filterScheme)rows=rows.filter(row=>row.scheme===filterScheme);
 if(peers)rows=rows.flatMap(bucket=>(['live','replacements'] as const).flatMap(roster=>{
  const entries=bucket[roster] as Row[];
  return entries.map(entry=>({...entry,roster,bucket:String(bucket.prefix)+' / '+bucket.depth,refreshed:bucket.refreshed}));
 }));
 const columns=[...new Set(rows.flatMap(row=>Object.keys(row)))];
 return <article className="panel"><div className="panel-title"><h2>{label(collection.split('/').at(-1)!)}{scope&&' — '+scope}</h2><code>%{agent}</code></div><Status {...q} refresh={()=>{if(cursors.length>1)setCursors(['start']);else q.refresh();setExpanded(undefined);}}/>
 <p className="muted">{peers?'Last contact and failure counts are observations, not online/offline guarantees. Pages contain up to ten buckets.':scoped||filterScheme?'Bounded scan: pages may contain no matching rows and still have a next page. Refresh starts from the first page.':'Live view; records can change between pages. Refresh starts from the first page.'}</p>
 <div className="table-scroll"><table><thead><tr>{columns.map(key=><th key={key}>{label(key)}</th>)}{detail&&<th>Inspect</th>}</tr></thead>
 <tbody>{rows.map((row,index)=><tr key={index}>{columns.map(key=><td key={key}><Value value={row[key]} field={key}/></td>)}{detail&&<td><button onClick={()=>setExpanded(String(row.key||row.content||row.peer))}>Records</button></td>}</tr>)}</tbody></table></div>
 {q.data&&rows.length===0&&<div className="empty"><strong>No entries on this page</strong><p>{q.data.next?'More entries may be available on the next page.':'No matching entries at the last refresh.'}</p></div>}
 {expanded&&<section><div className="panel-title"><h3>Details <code>{expanded}</code></h3><button onClick={()=>setExpanded(undefined)}>Close</button></div><RecordDetails key={expanded} agent={agent} collection={collection==='replicas'?'records':collection==='delivery'?'deliveries':collection} id={expanded}/></section>}
 <div className="pager"><button disabled={cursors.length<2||q.loading} onClick={()=>{setCursors(cursors.slice(0,-1));setExpanded(undefined);}}>Previous</button><span>Page {cursors.length}</span><button disabled={!q.data?.next||q.loading} onClick={()=>{setCursors([...cursors,q.data!.next!]);setExpanded(undefined);}}>Next</button></div>
 </article>;
}
function Introductions(){
 const q=useQuery('introduction-policy',()=>inspect<Row>('kademlia','introductions/summary'));
 const [action,setAction]=useState('adapter'),[fields,setFields]=useState({protocol:'groundwire-1',agent:'groundwire-introduction',scheme:'groundwire',protocols:'groundwire-1',ship:'',evidence:'{"groundwire-1":"0w..."}'});
 const [busy,setBusy]=useState(false),[message,setMessage]=useState(''),[epoch,setEpoch]=useState(0);
 const [scheme,setScheme]=useState('groundwire'),[schemeDraft,setSchemeDraft]=useState('groundwire');
 const [adapter,setAdapter]=useState('groundwire-introduction'),[adapterDraft,setAdapterDraft]=useState('groundwire-introduction');
 const status=useQuery('introduction-adapter/'+adapter,()=>inspect<Row>(adapter,'summary'),5000);
 const update=(key:string,value:string)=>setFields({...fields,[key]:value});
 async function save(remove=false){
  if(!q.data)return;
  setBusy(true);setMessage('');
  try{
   const command=introductionCommand(String(q.data.revision),action,fields,remove);
   if(!window.confirm('Apply introduction policy change? This cancels pending introductions and clears cached approvals.'))return;
   await configureIntroduction(command);q.refresh();setEpoch(x=>x+1);setMessage('Applied.');
  }catch(e){setMessage(errorText(e)+' Reload policy if another client changed it.');}finally{setBusy(false);}
 }
 return <>
 <article className="panel settings-panel"><h2>Introduction policy</h2><Status {...q}/><Fields row={q.data||{}}/>
 <p>Adapters import transport identities independently of record verifiers. A required protocol with no available adapter fails closed. Changes affect all applications.</p>
 <form onSubmit={e=>{e.preventDefault();void save();}} className="scheme-editor introduction-editor">
 <label>Configure<select value={action} onChange={e=>setAction(e.target.value)}><option value="adapter">Protocol adapter</option><option value="require">Scheme requirements</option><option value="seed">Bootstrap evidence</option></select></label>
 {action==='adapter'?<><label>Protocol<input value={fields.protocol} onChange={e=>update('protocol',e.target.value)}/></label><label>Local adapter agent<input value={fields.agent} onChange={e=>update('agent',e.target.value)}/></label></>:<label>Scheme<input value={fields.scheme} onChange={e=>update('scheme',e.target.value)}/></label>}
 {action==='require'&&<label>Required protocols (blank clears requirements)<textarea value={fields.protocols} onChange={e=>update('protocols',e.target.value)}/></label>}
 {action==='seed'&&<><label>Bootstrap ship<input value={fields.ship} onChange={e=>update('ship',e.target.value)} placeholder="~ship"/></label><label>Evidence JSON<textarea rows={5} spellCheck={false} value={fields.evidence} onChange={e=>update('evidence',e.target.value)}/></label><p className="muted">Map each protocol to its jammed @uw bundle. This replaces all evidence for this scheme/ship, not the scheme’s bootstrap ship list. Add that ship under Schemes too. Payloads are never returned by diagnostics; retain your source bundles.</p></>}
 <div className="actions"><button disabled={busy||q.loading||!q.data}>Apply policy</button>{action!=='require'&&<button type="button" disabled={busy||q.loading||!q.data} onClick={()=>void save(true)}>Remove {action==='seed'?'evidence':'adapter'}</button>}<span role="status">{message}</span></div></form></article>
 <ListView key={'adapters'+epoch} agent="kademlia" collection="introductions/adapters"/>
 <ListView key={'requirements'+epoch} agent="kademlia" collection="introductions/requirements"/>
 <form className="toolbar" onSubmit={e=>{e.preventDefault();try{setScheme(introductionTerm(schemeDraft));}catch(e){setMessage(errorText(e));}}}><label>Inspect bootstrap bundles for scheme<input value={schemeDraft} onChange={e=>setSchemeDraft(e.target.value)}/></label><button>Inspect</button></form>
 <ListView key={scheme+epoch} agent="kademlia" collection={'introductions/seeds/'+scheme}/>
 <ListView agent="kademlia" collection="introductions/pending" automatic/>
 <ListView agent="kademlia" collection="introductions/failures" automatic/>
 <p className="muted">Failure previews show at most 20 peers per lookup and disappear with lookup state; they are not a permanent event log.</p>
 <form className="toolbar" onSubmit={e=>{e.preventDefault();try{setAdapter(introductionTerm(adapterDraft));}catch(e){setMessage(errorText(e));}}}><label>Inspect adapter agent<input value={adapterDraft} onChange={e=>setAdapterDraft(e.target.value)}/></label><button>Inspect</button></form>
 <article className="panel"><h2>Adapter status</h2><Status {...status}/><Fields row={status.data||{}}/><p className="muted">Optional adapters may not be installed. This view uses the Groundwire adapter admin interface. A caller timeout does not cancel an in-progress gw-btc import.</p></article>
 <ConfigForm key={adapter} agent={adapter}/><ListView key={'queue'+adapter} agent={adapter} collection="pending" automatic/>
 </>;
}
const largeRecordBudget:Settings={'body-bytes':'65536','evidence-bytes':'1052672','record-bytes':'1122304','response-bytes':'4194304'};
function RecordBudget({agent,scheme}:{agent:Agent;scheme:string}) {
 const q=useQuery('record-budget/'+agent+'/'+scheme,()=>inspect<Settings|null>(agent,'scheme/'+encodeURIComponent(scheme)+'/budget'));
 const [draft,setDraft]=useState<Settings>(),[busy,setBusy]=useState(false),[message,setMessage]=useState('');
 const current=draft||editableSettings(q.data||largeRecordBudget);
 async function save(remove=false){
  setBusy(true);setMessage('');
  try{await configureRecordBudget(agent,scheme,remove?null:normalize(current));setDraft(undefined);q.refresh();setMessage('Applied.');}
  catch(error){setMessage(errorText(error));}finally{setBusy(false);}
 }
 return <article className="panel settings-panel"><h3>%{scheme} — %{agent} record budget</h3><Status {...q}/>
 <p>{q.data?'Explicit large-record opt-in.':'Ordinary limits apply. The proposed opt-in values below are not yet enabled.'} Configure all three agents to verify and replicate larger records. Values are bytes.</p>
 <div className="fields">{Object.entries(current).map(([key,value])=><label key={key}>{label(key)}<input value={String(value)} disabled={busy} onChange={e=>setDraft({...current,[key]:e.target.value})}/></label>)}</div>
 <div className="actions"><button disabled={busy||q.loading||!!q.error} onClick={()=>void save()}>Apply opt-in</button><button disabled={busy||!q.data} onClick={()=>void save(true)}>Use ordinary limits</button><span role="status">{message}</span></div></article>;
}
function SchemeEditor({row,revision,refresh}:{row:Row;revision:string;refresh:()=>void}){
 const scheme=String(row.scheme),builtin=scheme==='urbit';
 const [verifier,setVerifier]=useState(String(row.verifier||''));
 const [seeds,setSeeds]=useState((row.seeds as string[]).join('\n'));
 const [busy,setBusy]=useState(false),[message,setMessage]=useState('');
 async function change(action:SchemeAction){
  if(action==='leave'&&!window.confirm('Leave %'+scheme+'? This removes its local routing table and replicas.'))return;
  if(action==='unregister'&&!window.confirm('Remove the verifier for %'+scheme+'? New verification will be unavailable; approved records are retained.'))return;
  setBusy(true);setMessage('');
  try{await configureScheme(schemeCommand(revision,scheme,action,verifier,seeds));setMessage('Applied.');refresh();}
  catch(e){setMessage(errorText(e)+' Refresh the registry if it changed elsewhere.');}finally{setBusy(false);}
 }
 return <><article className="panel settings-panel scheme-editor"><h2>%{scheme}</h2><Fields row={row}/>
 <p>Registration selects a verifier. Participation enables replica storage and a separate routing table; client-only applications can still query and publish.</p>
 <div className="toolbar"><label>Verifier agent<input value={verifier} onChange={e=>setVerifier(e.target.value)} disabled={builtin||busy} placeholder="verifier-agent"/></label>
 <button disabled={builtin||busy||!verifier} onClick={()=>void change('register')}>Register / replace verifier</button><button disabled={builtin||busy||!row.verifier} onClick={()=>void change('unregister')}>Unregister</button></div>
 {builtin&&<p className="muted">The built-in Urbit verifier cannot be replaced or unregistered.</p>}
 <div className="actions"><button disabled={busy||(!row.joined&&!row.verifier&&!builtin)} onClick={()=>void change(row.joined?'leave':'join')}>{row.joined?'Leave scheme':'Join scheme'}</button></div>
 {isLocalBootstrap(row.joined===true,row['default-bootstraps']??row['default-bootstrap'],window.ship||'')&&<p className="notice"><strong>{'~'+(window.ship||'').replace(/^~/,'')} (this ship)</strong> is a default bootstrap peer for this scheme. It does not need to connect to itself.</p>}
 <label className="scheme-seeds">Other bootstrap ships to connect to<textarea rows={3} value={seeds} onChange={e=>setSeeds(e.target.value)} placeholder="No outgoing bootstrap ships configured" disabled={busy}/></label>
 <button disabled={busy} onClick={()=>void change('set-seeds')}>Apply bootstrap ships</button><p role="status">{message}</p>
 </article>{!builtin&&agents.map(agent=><RecordBudget key={agent+scheme} agent={agent} scheme={scheme}/>)}<p className="muted">Use Peers, Local announcements, and Replicas to inspect the selected scheme on each page.</p></>;
}
function Schemes(){
 const usage=useQuery('verification-usage',()=>inspect<Row>('kademlia','verification-usage'));
 const [cursor,setCursor]=useState('start');
 const q=useQuery('schemes/'+cursor,()=>inspect<Page&{revision:string}>('kademlia','schemes/'+cursor+'/50'));
 const [selected,setSelected]=useState('urbit'),[scheme,setScheme]=useState(''),[verifier,setVerifier]=useState('');
 const [message,setMessage]=useState(''),[busy,setBusy]=useState(false);
 const row=q.data?.items.find(x=>x.scheme===selected);
 async function register(){if(!q.data)return;setBusy(true);setMessage('');try{await configureScheme(schemeCommand(q.data.revision,scheme,'register',verifier));setSelected(scheme.replace(/^%/,''));setCursor('start');q.refresh();setMessage('Registered. Join separately to participate.');}catch(e){setMessage(errorText(e));}finally{setBusy(false);}}
 return <><article className="panel"><h2>Scheme registry</h2><Status {...q}/><div className="toolbar"><label>Scheme<select value={row?selected:''} onChange={e=>setSelected(e.target.value)}><option value="" disabled>Select a scheme</option>{q.data?.items.map(r=><option key={String(r.scheme)} value={String(r.scheme)}>%{String(r.scheme)} — {r.joined?'participating':'client only'}</option>)}</select></label><button disabled={cursor==='start'} onClick={()=>setCursor('start')}>First page</button><button disabled={!q.data?.next} onClick={()=>setCursor(q.data!.next!)}>Next page</button></div>
 <details><summary>Register a scheme</summary><form className="toolbar" onSubmit={e=>{e.preventDefault();void register();}}><label>Scheme tag<input required value={scheme} onChange={e=>setScheme(e.target.value)} placeholder="example"/></label><label>Verifier agent<input required value={verifier} onChange={e=>setVerifier(e.target.value)} placeholder="example-verifier"/></label><button disabled={busy||!q.data}>Register</button></form></details><p role="status">{message}</p></article>
 {row&&q.data&&<SchemeEditor key={selected+q.data.revision} row={row} revision={q.data.revision} refresh={q.refresh}/>}
 <ListView agent="kademlia" collection="verification" scope="all schemes" automatic/>
 <article className="panel"><h3>Shared verification budget</h3><Status {...usage}/><Fields row={usage.data||{}}/></article>
 </>;
}
export default function App(){
 const [section,setSection]=useState<Section>('Overview');
 const [agent,setAgent]=useState<Agent>('content-routing');
 const [collection,setCollection]=useState('origins');
 const registry=useQuery('inspection-schemes',schemeRows);
 const [selectedScheme,setSelectedScheme]=useState('urbit');
 const [activityScheme,setActivityScheme]=useState('');
 const selected=registry.data?.find(row=>row.scheme===selectedScheme);
 const scoped=['Overview','Peers','Local announcements','Replicas'].includes(section);
 function navigate(next:Section){setSection(next);setCollection(next==='Activity'?'active':'origins');if(next!=='Activity'&&agent==='kademlia')setAgent('content-routing');registry.refresh();}
 const collections=section==='Activity'?['active','pending','completed','delivery']:agent==='content-routing'?['claims','names','origins']:['topics','origins'];
 return <div className="shell"><aside><a className="brand" href="/apps/kademlia/"><span className="brand-symbol">K</span><span>Kademlia<small>NETWORK CONTROL</small></span></a>
 <nav aria-label="Main">{sections.map((item,i)=><button className={section===item?'selected':''} key={item} onClick={()=>navigate(item)}><span>0{i+1}</span>{item}</button>)}</nav><div className="sidebar-note"><span className="dot"/>Local ship<code>{window.ship?'~'+window.ship.replace(/^~/,''):'Authenticated session'}</code><a href="/apps/grid/">Back to Landscape ↗</a></div></aside>
 <main><header><div className="eyebrow">KADEMLIA / ADMINISTRATION</div><h1>{section}</h1><p>{section==='Introductions'?'Configure peer identity introductions and inspect adapter queues and failures.':section==='Schemes'?'Manage scheme registration, participation, bootstrap peers, and record budgets.':section==='Overview'?'A view into your ship’s routing and discovery services.':section==='Local announcements'?'Metadata originated by this ship. Content bytes remain with the publishing applications.':section==='Replicas'?'Leased metadata held for the network—not copies of the content itself.':section==='Activity'?'Current work and retained results. This is not a historical activity log.':section==='Settings'?'Configure each shared service independently. Changes affect all apps using it.':'Routing contacts in the selected scheme.'}</p></header>
 {scoped&&<article className="panel"><div className="toolbar"><label>Scheme<select value={selected?selectedScheme:''} onChange={e=>setSelectedScheme(e.target.value)}><option value="" disabled>Select a registered scheme</option>{registry.data?.map(row=><option key={String(row.scheme)} value={String(row.scheme)}>%{String(row.scheme)}{row.joined?'':' — client only'}</option>)}</select></label></div><Status {...registry}/>{!registry.loading&&!registry.error&&!selected&&<p>Select a registered scheme to inspect its data. Unavailable schemes are not silently replaced with Urbit.</p>}</article>}
 {section==='Overview'&&<><div className="notice">Routing statistics below follow the selected scheme. Service totals are shared across all schemes. Summaries refresh every five seconds while visible.</div>{selected&&<SchemeOverview key={selectedScheme} scheme={selectedScheme}/>}<div className="overview">{agents.map(app=><OverviewCard key={app} agent={app}/>)}</div></>}
 {section==='Settings'&&agents.map(app=><ConfigForm key={app} agent={app}/>)}
 {section==='Schemes'&&<Schemes/>}
 {section==='Introductions'&&<Introductions/>}
 {section==='Peers'&&selected&&<><article className="panel"><h2>Peers — %{selectedScheme}</h2><p>Contacts learned in this scheme's routing table. Configure its bootstrap peers under Schemes.</p><button onClick={()=>navigate('Schemes')}>Configure schemes</button></article>{selected.joined?<ListView key={selectedScheme} agent="kademlia" collection={inventoryPath(selectedScheme,'peers')} scope={'%'+selectedScheme}/>:<p className="notice">Client-only: no retained local routing table for %{selectedScheme}.</p>}</>}
 {['Local announcements','Replicas','Activity'].includes(section)&&<><div className="toolbar"><label>Service<select value={agent} onChange={e=>{setAgent(e.target.value as Agent);setCollection(section==='Activity'?'active':'origins');}}>{agents.filter(a=>section==='Activity'||a!=='kademlia').map(a=><option key={a} value={a}>{titles[a]}</option>)}</select></label>
 {section!=='Replicas'&&<label>View<select value={collection} onChange={e=>setCollection(e.target.value)}>{collections.map(x=><option key={x} value={x}>{label(x)}</option>)}</select></label>}</div>
 {section==='Activity'?<><p className="notice">{activityScope(agent,collection)}</p>{['active','pending'].includes(collection)&&<label>Filter scheme<select value={activityScheme} onChange={e=>setActivityScheme(e.target.value)}><option value="">All schemes</option>{registry.data?.map(row=><option key={String(row.scheme)} value={String(row.scheme)}>%{String(row.scheme)}</option>)}</select></label>}<ListView key={section+agent+collection+activityScheme} agent={agent} collection={collection} scope={collection==='delivery'?'shared across schemes':collection==='completed'?(agent==='kademlia'?'scheme not retained':'Urbit explicit-ID API'):activityScheme?'%'+activityScheme:'all schemes'} filterScheme={['active','pending'].includes(collection)?activityScheme:''} automatic/></>
 :selected&&<><p className="notice">{section==='Replicas'?'Authenticated replica records for the selected scheme. Expand records for bounded metadata previews.':'Local metadata and retained origin records for the selected scheme. One-shot generic publications do not create retained origins. Names and topic heads may remain after withdrawal for revision history.'}</p><ListView key={section+agent+collection+selectedScheme} agent={agent} collection={inventoryPath(selectedScheme,section==='Replicas'?'replicas':collection)} scope={'%'+selectedScheme}/></>}</>}
 <footer>Admin interface v1 · Local configuration & inspection</footer>
 </main></div>;
}
