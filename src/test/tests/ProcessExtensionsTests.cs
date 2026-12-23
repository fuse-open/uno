using System;
using System.Diagnostics;
using System.Linq;
using NUnit.Framework;
using Uno.Diagnostics;

namespace Uno.TestRunner.Tests
{
    [Platform("Win")]
    class ProcessExtensionsTests
    {
        [Test]
        public void ParentOfChildIsCurrentProcess()
        {
            using (var child = StartChild())
            {
                var parent = child.GetParent();
                child.StandardInput.Close();
                child.WaitForExit();

                Assert.That(parent?.Id, Is.EqualTo(Environment.ProcessId));
            }
        }

        [Test]
        public void CurrentProcessHasParents()
        {
            var parents = Process.GetCurrentProcess().GetParents();

            Assert.That(parents, Is.Not.Empty);
            Assert.That(parents.Select(p => p.Id), Is.Unique);
        }

        [Test]
        public void ExitedOrInaccessibleProcessDoesNotThrow()
        {
            using (var child = StartChild())
            {
                child.StandardInput.Close();
                child.WaitForExit();

                Assert.That(() => child.GetParents(), Throws.Nothing);
            }

            // The System process can only be opened by administrators.
            using (var system = Process.GetProcessById(4))
                Assert.That(system.GetParents(), Is.Empty);
        }

        static Process StartChild()
        {
            // Without arguments, cmd.exe runs until its input is closed.
            return Process.Start(new ProcessStartInfo("cmd.exe")
            {
                CreateNoWindow = true,
                UseShellExecute = false,
                RedirectStandardInput = true,
                RedirectStandardOutput = true
            });
        }
    }
}
