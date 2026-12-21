using Uno.Time.Calendars;
using Uno.Time.Text;

namespace Uno.Time
{
    public struct LocalDate
    {
        private readonly LocalDateTime _localTime;

        public LocalDate(int year, int month, int day)
            : this(year, month, day, CalendarSystem.Iso)
        {
        }

        public LocalDate(int year, int month, int day, CalendarSystem calendar)
            : this(new LocalDateTime(year, month, day, 0, 0, calendar))
        {
        }

        public LocalDate(Era era, int yearOfEra, int month, int day)
            : this(era, yearOfEra, month, day, CalendarSystem.Iso)
        {
        }

        public LocalDate(Era era, int yearOfEra, int month, int day, CalendarSystem calendar)
            : this(new LocalDateTime(Preconditions.CheckNotNull(calendar, "calendar").GetInstant(era, yearOfEra, month, day), calendar))
        {
        }

        internal LocalDate(LocalDateTime localTime)
        {
            _localTime = localTime;
        }

        public CalendarSystem Calendar => _localTime.Calendar;

        public int Year => _localTime.Year;

        public int Month => _localTime.Month;

        public int Day => _localTime.Day;

        public IsoDayOfWeek IsoDayOfWeek => _localTime.IsoDayOfWeek;

        public int DayOfWeek => _localTime.DayOfWeek;

        public int WeekYear => _localTime.WeekYear;

        public int WeekOfWeekYear => _localTime.WeekOfWeekYear;

        public int YearOfCentury => _localTime.YearOfCentury;

        public int YearOfEra => _localTime.YearOfEra;

        public Era Era => _localTime.Era;

        public int DayOfYear => _localTime.DayOfYear;

        public LocalDateTime AtMidnight() => _localTime;

        public LocalDateTime At(LocalTime time) => this + time;

        public static LocalDate FromWeekYearWeekAndDay(int weekYear, int weekOfWeekYear, IsoDayOfWeek dayOfWeek)
        {
            Instant instant = CalendarSystem.Iso.GetInstantFromWeekYearWeekAndDayOfWeek(weekYear, weekOfWeekYear, dayOfWeek);
            return new LocalDate(new LocalDateTime(instant));
        }

        public static LocalDate operator +(LocalDate date, Period period)
        {
            Preconditions.CheckNotNull(period, "period");
            Preconditions.CheckArgument(!period.HasTimeComponent, "period", "Cannot add a period with a time component to a date");
            return new LocalDate(date._localTime + period);
        }

        public static LocalDate Add(LocalDate date, Period period) => date + period;

        public LocalDate Plus(Period period) => this + period;

        public static LocalDateTime operator +(LocalDate date, LocalTime time)
        {
            Instant localDateInstant = date._localTime.Instant;
            Instant localInstant = new Instant(localDateInstant.Ticks + time.TickOfDay);
            return new LocalDateTime(localInstant, date._localTime.Calendar);
        }

        public static LocalDate operator -(LocalDate date, Period period)
        {
            Preconditions.CheckNotNull(period, "period");
            Preconditions.CheckArgument(!period.HasTimeComponent, "period", "Cannot subtract a period with a time component from a date");
            return new LocalDate(date._localTime - period);
        }

        public static LocalDate Subtract(LocalDate date, Period period) => date - period;

        public LocalDate Minus(Period period) => this - period;

        public LocalDate WithCalendar(CalendarSystem calendarSystem) => new LocalDate(_localTime.WithCalendar(calendarSystem));

        public LocalDate PlusYears(int years) => new LocalDate(_localTime.PlusYears(years));

        public LocalDate PlusMonths(int months) => new LocalDate(_localTime.PlusMonths(months));

        public LocalDate PlusDays(int days) => new LocalDate(_localTime.PlusDays(days));

        public LocalDate PlusWeeks(int weeks) => new LocalDate(_localTime.PlusWeeks(weeks));

        public LocalDate Next(IsoDayOfWeek targetDayOfWeek) => new LocalDate(_localTime.Next(targetDayOfWeek));

        public LocalDate Previous(IsoDayOfWeek targetDayOfWeek) => new LocalDate(_localTime.Previous(targetDayOfWeek));

        public override int GetHashCode() => _localTime.GetHashCode();

        public override bool Equals(object obj)
        {
            if (obj is LocalDate)
            {
                return this == (LocalDate)obj;
            }
            return false;
        }

        public bool Equals(LocalDate other) => this == other;

        public static bool operator ==(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime == rhs._localTime;
        }

        public static bool operator !=(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime != rhs._localTime;
        }

        public static bool operator <(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime < rhs._localTime;
        }

        public static bool operator <=(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime <= rhs._localTime;
        }

        public static bool operator >(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime > rhs._localTime;
        }

        public static bool operator >=(LocalDate lhs, LocalDate rhs)
        {
            return lhs._localTime >= rhs._localTime;
        }

        public override string ToString() => LocalDatePattern.GeneralIsoPattern.Format(this);

    }
}
