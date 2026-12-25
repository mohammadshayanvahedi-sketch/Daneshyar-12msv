import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "دانش‌یار | پنل مدیریت",
  description: "پیش‌نمایش پنل مدیریتی چندمدرسه‌ای دانش‌یار",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="fa" dir="rtl">
      <body>{children}</body>
    </html>
  );
}
