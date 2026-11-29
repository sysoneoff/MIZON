"""Real SQLCipher host stress/recovery checks. These are NOT device benchmarks."""
from pathlib import Path
import ctypes as c, os, time, json, tempfile, subprocess, sys, statistics, sqlite3, datetime

ROOT=Path(__file__).resolve().parents[1]
LIB=os.environ.get('MIZON_SQLCIPHER_PATH')
if not LIB: raise SystemExit('Set MIZON_SQLCIPHER_PATH to the verified SQLCipher library')
lib=c.CDLL(LIB)
lib.sqlite3_open.argtypes=[c.c_char_p,c.POINTER(c.c_void_p)];lib.sqlite3_open.restype=c.c_int
lib.sqlite3_exec.argtypes=[c.c_void_p,c.c_char_p,c.c_void_p,c.c_void_p,c.POINTER(c.c_char_p)];lib.sqlite3_exec.restype=c.c_int
lib.sqlite3_close.argtypes=[c.c_void_p];lib.sqlite3_close.restype=c.c_int
lib.sqlite3_prepare_v2.argtypes=[c.c_void_p,c.c_char_p,c.c_int,c.POINTER(c.c_void_p),c.c_void_p];lib.sqlite3_prepare_v2.restype=c.c_int
lib.sqlite3_step.argtypes=[c.c_void_p];lib.sqlite3_step.restype=c.c_int
lib.sqlite3_column_text.argtypes=[c.c_void_p,c.c_int];lib.sqlite3_column_text.restype=c.c_char_p
lib.sqlite3_finalize.argtypes=[c.c_void_p];lib.sqlite3_finalize.restype=c.c_int

class DB:
 def __init__(self,path,key):
  self.handle=c.c_void_p()
  if lib.sqlite3_open(str(path).encode(),c.byref(self.handle)):raise RuntimeError('Cannot open SQLCipher')
  self.execute('PRAGMA key="x\''+key+'\'"; PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL; PRAGMA synchronous=FULL; PRAGMA temp_store=MEMORY;')
 def execute(self,sql):
  error=c.c_char_p()
  code=lib.sqlite3_exec(self.handle,sql.encode(),None,None,c.byref(error))
  if code:raise RuntimeError((error.value or b'SQL failure').decode())
 def scalar(self,sql):
  statement=c.c_void_p()
  if lib.sqlite3_prepare_v2(self.handle,sql.encode(),-1,c.byref(statement),None):raise RuntimeError('Prepare failure')
  try:
   if lib.sqlite3_step(statement)!=100: return None
   value=lib.sqlite3_column_text(statement,0)
   return value.decode() if value else None
  finally:lib.sqlite3_finalize(statement)
 def close(self):lib.sqlite3_close(self.handle)

if len(sys.argv)>1 and sys.argv[1]=='--crash-child':
 db=DB(sys.argv[2],sys.argv[3]);db.execute('BEGIN IMMEDIATE; INSERT INTO settings(scope,key,value) VALUES(\'app\',\'interrupted\',\'must roll back\');')
 Path(sys.argv[4]).write_text('ready')
 # The parent kills this process while a real encrypted SQLite write is pending.
 while True:time.sleep(.1)

with tempfile.TemporaryDirectory(prefix='mizon-stress-') as tmp:
 path=Path(tmp)/'stress.db';key=os.urandom(32).hex();db=DB(path,key)
 version=db.scalar('PRAGMA cipher_version')
 assert version,'Plaintext SQLite is forbidden in this test'
 for file in sorted((ROOT/'database/migrations').glob('*.sql')):
  for statement in file.read_text().split('-- @statement'):
   if statement.strip():db.execute(statement)
 db.execute("INSERT INTO currencies VALUES('UZS',2,'UZS'); INSERT INTO profiles(id,name,type,base_currency,created_at) VALUES('p','Stress test','personal','UZS',0);")
 db.execute("INSERT INTO accounts(id,profile_id,name,kind,currency_code) VALUES('cash','p','Cash','asset','UZS'),('expense','p','Expense','expense','UZS'); INSERT INTO wallets(id,profile_id,account_id,currency_code,name,type,color) VALUES('w','p','cash','UZS','Cash','cash',4281425141);")
 count=100001;start=time.perf_counter();today=datetime.date.today()
 db.execute('BEGIN IMMEDIATE')
 for batch in range(0,count,500):
  commands=[]
  for i in range(batch,min(batch+500,count)):
   date=(today-datetime.timedelta(days=i%365)).isoformat()
   title=f'Coffee {i}';amount=i%100000+1
   commands.append(f"INSERT INTO transactions(id,profile_id,kind,title,happened_at,local_date,created_at) VALUES('t{i}','p','expense','{title}',{i},'{date}',0);")
   commands.append(f"INSERT INTO ledger_entries(id,profile_id,transaction_id,account_id,currency_code,minor,book_minor,rate_snapshot) VALUES('e{i}a','p','t{i}','cash','UZS',{-amount},{-amount},'1/1'),('e{i}b','p','t{i}','expense','UZS',{amount},{amount},'1/1');")
   commands.append(f"UPDATE transactions SET status='posted' WHERE id='t{i}';")
  db.execute(''.join(commands))
 db.execute('COMMIT');seed=time.perf_counter()-start
 db.execute("INSERT INTO daily_summaries SELECT 'p',t.local_date,0,sum(e.book_minor) FROM ledger_entries e JOIN transactions t ON t.id=e.transaction_id WHERE e.account_id='expense' AND t.status='posted' GROUP BY t.local_date;")
 def benchmark(sql,repetitions=30):
  samples=[]
  for _ in range(repetitions):
   start=time.perf_counter();db.scalar(sql);samples.append((time.perf_counter()-start)*1000)
  return {'median_ms':round(statistics.median(samples),3),'p95_ms':round(sorted(samples)[int(.95*(len(samples)-1))],3),'samples':len(samples)}
 month=today.isoformat()[:7]
 search=benchmark("SELECT count(*) FROM transactions WHERE profile_id='p' AND status='posted' AND (title LIKE '%Coffee 999%' OR note LIKE '%Coffee 999%')")
 report=benchmark(f"SELECT sum(expense_minor) FROM daily_summaries WHERE profile_id='p' AND local_date BETWEEN '{month}-01' AND '{today.isoformat()}'")
 page=benchmark("SELECT id FROM transactions WHERE profile_id='p' AND status='posted' ORDER BY happened_at DESC,id DESC LIMIT 60")
 balance=benchmark("SELECT minor FROM account_balances WHERE account_id='cash'")
 save_samples=[]
 for i in range(30):
  start=time.perf_counter();db.execute(f"BEGIN IMMEDIATE; INSERT INTO transactions(id,profile_id,kind,title,happened_at,local_date,created_at) VALUES('sample{i}','p','expense','Benchmark',0,'{today.isoformat()}',0); INSERT INTO ledger_entries(id,profile_id,transaction_id,account_id,currency_code,minor,book_minor,rate_snapshot) VALUES('sa{i}','p','sample{i}','cash','UZS',-100,-100,'1/1'),('sb{i}','p','sample{i}','expense','UZS',100,100,'1/1'); UPDATE transactions SET status='posted' WHERE id='sample{i}'; COMMIT;");save_samples.append((time.perf_counter()-start)*1000)
 save={'median_ms':round(statistics.median(save_samples),3),'p95_ms':round(sorted(save_samples)[28],3),'samples':30,'scope':'encrypted SQL write and trigger validation; excludes Flutter repository aggregates'}
 assert db.scalar('PRAGMA integrity_check')=='ok'
 assert db.scalar('PRAGMA foreign_key_check') is None
 assert db.scalar("SELECT count(*) FROM (SELECT transaction_id FROM ledger_entries GROUP BY transaction_id HAVING sum(book_minor)<>0)")=='0'
 db.execute('PRAGMA wal_checkpoint(TRUNCATE)');db.close()
 assert path.read_bytes()[:16]!=b'SQLite format 3\0'
 try:sqlite3.connect(path).execute('SELECT count(*) FROM sqlite_master').fetchone();raise AssertionError('Plaintext read must fail')
 except sqlite3.DatabaseError:pass
 wrong=False
 try:
  bad=DB(path,os.urandom(32).hex());bad.scalar('SELECT count(*) FROM sqlite_master')
 except RuntimeError:wrong=True
 assert wrong,'A wrong SQLCipher key must fail'
 ready=Path(tmp)/'ready'
 child=subprocess.Popen([sys.executable,__file__,'--crash-child',str(path),key,str(ready)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
 deadline=time.monotonic()+10
 while not ready.exists() and time.monotonic()<deadline:time.sleep(.02)
 assert ready.exists(),'Crash child did not open the pending transaction'
 child.kill();child.wait(timeout=5)
 recovered=DB(path,key);assert recovered.scalar("SELECT count(*) FROM settings WHERE key='interrupted'")=='0'
 assert recovered.scalar('PRAGMA integrity_check')=='ok'
 # Versioned DDL rollback: deliberately fail after a real schema mutation.
 recovered.execute('BEGIN; CREATE TABLE migration_probe(id TEXT);')
 try:recovered.execute('THIS IS INVALID SQL')
 except RuntimeError:recovered.execute('ROLLBACK')
 assert recovered.scalar("SELECT count(*) FROM sqlite_master WHERE name='migration_probe'")=='0'
 recovered.close()
 result={'environment':'Linux x86_64 host; not an Android/iOS device','sqlcipher':version,'transactions':count+30,'seed_seconds':round(seed,3),
  'search':search,'monthly_summary_query':report,'cursor_page':page,'wallet_balance':balance,'save':save,'checks':{
  'ledger_balanced':True,'foreign_keys':True,'encrypted_header':True,'plaintext_read_rejected':True,'wrong_key_rejected':True,
  'process_kill_rollback':True,'failed_migration_rollback':True},'device_targets':{'cold_start':'NOT RUN','save_100ms':'NOT DEVICE-VERIFIED','search_200ms':'NOT DEVICE-VERIFIED','report_300ms':'NOT DEVICE-VERIFIED','fps_60':'NOT RUN'}}
 (ROOT/'evidence').mkdir(exist_ok=True)
 (ROOT/'evidence/host-benchmark.json').write_text(json.dumps(result,indent=2))
 print(json.dumps(result,indent=2))
