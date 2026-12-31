# SwiftReply — Supabase Database & Real-Time Setup Guide

এই প্যাকেজে আপনার সর্বশেষ **SwiftReply** (Glassmorphism UI, 10 Orbiting Social Icons, 2.2s Circular Product Tour, Dark/Light Dashboard Mode, Dual Merchant + Main Admin Portal) প্রজেক্টটি **Supabase PostgreSQL + Realtime**-এর সাথে কানেক্ট করার জন্য সব ফাইল প্রস্তুত করে দেওয়া হয়েছে।

## প্যাকেজের ফাইলগুলো
- `index.html` — সম্পূর্ণ SwiftReply ওয়েব অ্যাপ (Supabase JS v2 CDN যুক্ত)
- `supabase/schema.sql` — সম্পূর্ণ ডেটাবেস টেবিল (`pricing_packages`, `merchant_accounts`, `leads`, `conversations`, `messages`, `products`, `social_posts`, `ai_faqs`, `payments`, `tasks`), **Row Level Security (RLS)** এবং **Realtime Publication**
- `supabase-config.js` — আপনার Supabase `Project URL` ও `anon key` বসানোর ফাইল
- `supabase-bridge.js` — রিয়েল-টাইম ডেটা সিংক ও সংযোগ স্ট্যাটাস ব্যাজ (কী না বসালে স্বয়ংক্রিয়ভাবে Demo Mode-এ চলবে)

---

## ধাপ ১: Supabase প্রজেক্ট তৈরি করুন
1. [https://supabase.com](https://supabase.com)-এ গিয়ে ফ্রি অ্যাকাউন্টে সাইন ইন করুন।
2. **New Project** সিলেক্ট করুন।
3. **Project Name**: `swiftreply-crm`, একটি শক্তিশালী **Database Password** দিন এবং নিকটবর্তী Region (যেমন `Singapore (ap-southeast-1)`) সিলেক্ট করে **Create new project** ক্লিক করুন।

## ধাপ ২: ডেটাবেস স্কিমা রান করুন
1. Supabase ড্যাশবোর্ডের বাম মেনু থেকে **SQL Editor** → **New query** খুলুন।
2. এই প্যাকেজের `supabase/schema.sql` ফাইলের পুরো কোড কপি করে পেস্ট করুন এবং **Run** বাটনে ক্লিক করুন।
3. এটি স্বয়ংক্রিয়ভাবে সব টেবিল, ৩টি ডিফল্ট প্রাইসিং প্যাকেজ (`Free Demo`, `Starter Plan ৳499`, `Pro Business ৳4,000`), RLS পলিসি এবং Realtime সেটআপ করবে।

## ধাপ ৩: API Key কপি করে `supabase-config.js`-এ বসান
1. Supabase ড্যাশবোর্ডে **Project Settings** → **API** যান।
2. দুটি মান কপি করুন:
   - **Project URL** (যেমন: `https://xxxxx.supabase.co`)
   - **anon public key** (কখনও `service_role` secret key ফ্রন্টএন্ডে ব্যবহার করবেন না!)
3. `supabase-config.js` খুলে মান দুটি বসিয়ে সেভ করুন:
```js
window.SWIFTREPLY_SUPABASE_CONFIG = {
  url: 'https://YOUR_PROJECT_ID.supabase.co',
  anonKey: 'YOUR_ANON_PUBLIC_KEY',
  enableRealtimeSync: true,
  syncTable: 'app_state_sync'
};
```

## ধাপ ৪: Auth ও Realtime যাচাই করুন
1. **Database** → **Replication** (বা **Publications → supabase_realtime**)-এ নিশ্চিত করুন `pricing_packages`, `leads`, `conversations`, `messages`, `products`, `social_posts`, `payments`, `tasks` চালু আছে।
2. **Authentication** → **Providers** → **Email** চালু রাখুন (মার্চেন্ট ও মেইন অ্যাডমিন লগইন সিকিউর করতে)।
3. প্রথম মেইন অ্যাডমিন ইউজার তৈরি করার পর Supabase SQL Editor-এ নিচের কোয়েরিটি চালিয়ে তার রোল `superadmin` করে দিন:
```sql
insert into public.merchant_accounts (auth_user_id, business_name, owner_name, email, role, plan_id, status)
values ('YOUR_AUTH_USER_UUID', 'SwiftReply HQ', 'Admin', 'admin@swiftreply.com', 'superadmin', 'p3', 'Active');
```

## ধাপ ৫: লাইভ ডিপ্লয় করুন
- **Vercel / Netlify / Cloudflare Pages**: পুরো ফোল্ডারটি ড্র্যাগ-অ্যান্ড-ড্রপ বা GitHub-এ পুশ করে ডিপ্লয় করুন।
- ডিপ্লয়ের পর Supabase **Authentication → URL Configuration**-এ আপনার লাইভ ডোমেইনটি **Site URL** হিসেবে যোগ করুন।
- সব ঠিক থাকলে পেজের নিচের বাম কোণায় সবুজ **`Supabase Live`** ব্যাজ দেখাবে!

## নিরাপত্তা নোট
- লাইভ পেমেন্টের (যেমন **SSLCommerz**) ভ্যালিডেশন ও `service_role` কী সবসময় ব্যাকএন্ড বা **Supabase Edge Functions**-এ রাখবেন, ব্রাউজারে নয়।
