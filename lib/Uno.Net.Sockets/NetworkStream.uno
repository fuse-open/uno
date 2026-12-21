using Uno;
using Uno.IO;
using Uno.Collections;
using Uno.Compiler.ExportTargetInterop;

namespace Uno.Net.Sockets
{

    [DotNetType("System.Net.Sockets.NetworkStream")]
    public class NetworkStream : Stream
    {
        protected Socket Socket => _socket;

        readonly Socket _socket;

        public NetworkStream(Socket socket)
        {
            _socket = socket;
        }

        public override long Length => 0;

        public override long Position
        {
            get { return 0; }
            set { }
        }

        public override void SetLength(long value) { }

        public override bool CanRead => true;

        public override bool CanWrite => true;

        public override bool CanSeek => false;

        public override int Read(byte[] dst, int byteOffset, int byteCount) =>
            _socket.Receive(dst, byteOffset, byteCount, SocketFlags.None);

        public override void Write(byte[] src, int byteOffset, int byteCount)
        {
            var sent = _socket.Send(src, byteOffset, byteCount, SocketFlags.None);

            if (sent != byteCount)
                throw new Exception("sent != byteCount");
        }

        public override long Seek(long byteOffset, SeekOrigin origin) => 0;

        public override void Flush() { }

        public virtual bool DataAvailable => _socket.Available > 0;
    }
}
