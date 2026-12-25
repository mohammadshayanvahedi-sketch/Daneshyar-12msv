const stats = [
  { label: "مدارس", value: "—", detail: "پس از اتصال سرور" },
  { label: "دانش‌آموزان", value: "—", detail: "اطلاعات مرکزی" },
  { label: "معلمان", value: "—", detail: "پرونده‌های آموزشی" },
  { label: "حضور امروز", value: "—", detail: "گزارش روزانه" },
];

const modules = [
  { title: "مدیریت مدارس", detail: "ساخت مدرسه و مدیریت عضویت‌ها", icon: "🏫" },
  { title: "مدیریت معلمان", detail: "پرونده، تخصص و تخصیص کلاس", icon: "👩‍🏫" },
  { title: "حضور و غیاب", detail: "جلسات، وضعیت‌ها و سوابق", icon: "📋" },
  { title: "سال تحصیلی", detail: "سال فعال، پایه‌ها و کلاس‌ها", icon: "📅" },
  { title: "کارنامه و نمرات", detail: "ارزیابی و گزارش پیشرفت", icon: "📊" },
  { title: "محتوای آموزشی", detail: "جزوه، PDF و منابع ویدئویی", icon: "📚" },
];

export default function AdminHomePage() {
  return (
    <main className="shell">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark">د</div>
          <div>
            <strong>دانش‌یار</strong>
            <span>پنل مدیریت</span>
          </div>
        </div>
        <div className="school-switcher">
          <span>مجموعه فعال</span>
          <strong>هنوز مدرسه‌ای متصل نیست</strong>
        </div>
        <nav aria-label="ناوبری اصلی">
          <a className="nav-item active" href="#overview">نمای کلی</a>
          <a className="nav-item" href="#modules">ماژول‌ها</a>
          <a className="nav-item" href="#status">وضعیت اتصال</a>
        </nav>
        <div className="sidebar-foot">نسخه ۱۰ • پیش‌نمایش رابط</div>
      </aside>

      <section className="content" id="overview">
        <header className="topbar">
          <div>
            <p className="eyebrow">سامانه یکپارچه آموزشی و مدیریتی</p>
            <h1>داشبورد مدیریت</h1>
            <p className="muted">نمای اولیه پنل وب دانش‌یار؛ آماده اتصال به API مرکزی در مرحله بعد</p>
          </div>
          <div className="user-chip"><span className="avatar">م</span><span>مدیر مجموعه</span></div>
        </header>

        <div className="notice" id="status">
          <span className="status-dot" />
          <div><strong>حالت پیش‌نمایش</strong><p>این رابط هنوز به Backend متصل نیست و داده واقعی نمایش نمی‌دهد.</p></div>
        </div>

        <section className="stats-grid" aria-label="آمار کلی">
          {stats.map((item) => (
            <article className="stat-card" key={item.label}>
              <span>{item.label}</span>
              <strong>{item.value}</strong>
              <small>{item.detail}</small>
            </article>
          ))}
        </section>

        <section className="modules-section" id="modules">
          <div className="section-heading"><div><p className="eyebrow">فضاهای کاری</p><h2>ماژول‌های سامانه</h2></div><span className="pill">طرح اولیه</span></div>
          <div className="modules-grid">
            {modules.map((module) => (
              <article className="module-card" key={module.title}>
                <div className="module-icon" aria-hidden="true">{module.icon}</div>
                <div><h3>{module.title}</h3><p>{module.detail}</p></div>
                <span className="arrow" aria-hidden="true">←</span>
              </article>
            ))}
          </div>
        </section>
        <footer>طراحی رابط نسخه ۱۰ • سازنده: محمد شایان واحدی</footer>
      </section>
    </main>
  );
}
