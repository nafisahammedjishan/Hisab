# Put Hishab on your iPhone (works anywhere)

Hishab runs online on a free PythonAnywhere account, and your iPhone opens it like an app from the
Home Screen. Works on Wi-Fi and mobile data; your PC does not need to be on.

## 1. Create the free account (on your Windows PC)
1. Go to https://www.pythonanywhere.com and click **Pricing & signup** → **Create a Beginner account** (free).
2. Pick a username — your app address will be `https://USERNAME.pythonanywhere.com`. Confirm your email.

## 2. Upload Hishab
1. Open the **Files** tab. Click **Upload a file** and choose `D:\Hisab\deploy\hishab-online.zip`.
2. Open the **Consoles** tab → **Bash**. Type this and press Enter:
   `unzip -o hishab-online.zip && ls hishab`
   You should see `server.py  web-preview  wsgi.py`.

## 3. Create the web app
1. Open the **Web** tab → **Add a new web app** → **Next** → choose **Manual configuration** (not Flask/Django) → **Python 3.12** (or the newest offered) → **Next**.
2. On the web app page, find **Code → WSGI configuration file** and click the link
   (`/var/www/USERNAME_pythonanywhere_com_wsgi.py`).
3. Delete everything in that file and paste these two lines (put your username in):
   ```python
   import sys; sys.path.insert(0, '/home/USERNAME/hishab')
   from wsgi import application
   ```
   Click **Save**.
4. Back on the **Web** tab: under **Security**, turn **Force HTTPS** on. Then click the green **Reload** button.
5. Open `https://USERNAME.pythonanywhere.com` in your PC browser. You'll see the setup screen:
   enter your name, a password (**at least 8 characters**), your balances and the day your money arrives.

## 4. Install on the iPhone
1. On the iPhone, open **Safari** (must be Safari) and go to `https://USERNAME.pythonanywhere.com`.
2. Unlock with your password.
3. Tap the **Share** button (square with an up-arrow) → scroll → **Add to Home Screen** → **Add**.
4. Open **Hishab** from your Home Screen. It opens full-screen, without the Safari bar.

## Keep it running (once a month)
Free web apps stop after 1 month unless you renew. PythonAnywhere emails you before that:
log in → **Web** tab → click **Run until 1 month from today**. Your data is kept either way.

## Optional: bring your PC data online
If you already entered expenses on the PC version: stop `start-server.bat`, then in PythonAnywhere
**Files** → open the `hishab` folder → create a folder named `data` → upload `D:\Hisab\data\hishab.db` into it →
**Web** tab → **Reload**. (Do this before creating the account online, or it will replace the online data.)

## Backups
A copy of the database is saved every day in `hishab/data/backups/` (last 30 days).
In the app: **Settings → Download Database Backup** to keep a copy on your phone or PC.

## Give a friend their own account
In the app: **Settings → Invite a friend → Copy invite**, and send it to them. They open the site, tap
**Create an account**, enter the code and pick a login name and password. Their data is completely separate from yours.
Tap **New code** any time to stop the old code from working (existing accounts keep working).

## Forgot a password?
**Consoles → Bash**: `cd hishab && python3 server.py --reset-password LOGINNAME` (for example `nafis`),
type the new password, then **Web → Reload**. Run it without a name to list all login names.

## Updating Hishab later
Upload a new `hishab-online.zip`, run `unzip -o hishab-online.zip` again in Bash, then **Web → Reload**.
Your data in `hishab/data/` is not touched by the zip.
